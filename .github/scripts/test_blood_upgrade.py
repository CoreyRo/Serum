import base64
import hashlib
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import blood_upgrade as upgrade


class UpgradeTests(unittest.TestCase):
    def test_current_and_unreviewed_releases_do_not_start_a_preview(self):
        upgrade.run("git", "restore", "--", "workspace.blood")
        with patch.object(upgrade, "REVIEWED", {"0.0.30": "b" * 64}), patch.object(upgrade, "output") as output:
            for tag in ("v0.0.30", "v0.0.31"):
                with self.subTest(tag=tag), patch.object(upgrade, "api", return_value={
                        "tag_name": tag, "draft": False, "prerelease": False}):
                    upgrade.detect()
                    output.assert_not_called()

    def test_release_selection(self):
        for tag, draft, prerelease, expected in [
            ("v0.0.31", False, False, "0.0.31"),
            ("v0.10.0", False, False, "0.10.0"),
            ("v0.0.30", False, False, None),
            ("v0.0.29", False, False, None),
            ("v0.0.31-rc1", False, True, None),
            ("v0.0.31", True, False, None),
            ("v0.0.31\ninvalid", False, False, None),
        ]:
            with self.subTest(tag=tag):
                self.assertEqual(upgrade.newer("0.0.30", dict(tag_name=tag, draft=draft,
                                                            prerelease=prerelease)), expected)

    def setUp(self):
        # Simulate the next release without adding an unreviewed compiler to the workflow.
        self.enterContext(patch.dict(upgrade.REVIEWED, {"0.0.31": "a" * 64}))
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        root = Path(self.temp.name)
        self.addCleanup(os.chdir, os.getcwd())
        (root / "checkout").mkdir()
        os.chdir(root / "checkout")
        upgrade.run("git", "init", "-q")
        self.workspace = Path("workspace.blood")
        self.workspace.write_bytes(b'Workspace { toolchain: "0.0.30" }\n')
        Path("build.sh").write_text("echo baseline\n")
        upgrade.run("git", "add", ".")
        upgrade.run("git", "-c", "user.name=Test", "-c", "user.email=test@localhost",
                    "commit", "-qm", "baseline")
        self.workspace.write_bytes(b'Workspace { toolchain: "0.0.31" }\n')
        self.outputs = root / "outputs"
        self.env = {"TARGET": "0.0.31", "GITHUB_OUTPUT": str(self.outputs),
                    "GITHUB_STEP_SUMMARY": str(root / "summary"), "GITHUB_SHA": "base",
                    "GITHUB_REPOSITORY": "example/fixture"}
        self.enterContext(patch.dict(os.environ, self.env))

    def test_preview_and_publish(self):
        upgrade.preview()
        values = dict(line.split("=", 1) for line in self.outputs.read_text().splitlines())
        self.assertEqual(hashlib.sha256(base64.b64decode(values["patch"])).hexdigest(), values["digest"])
        upgrade.run("git", "restore", "--", "workspace.blood")
        calls = []

        def fake_api(path, payload=None):
            calls.append((path, payload))
            if path.endswith("/git/ref/heads/main"):
                return {"object": {"sha": "base"}}
            if "/pulls?" in path or "/matching-refs/" in path:
                return []
            if path.endswith("/git/commits/base"):
                return {"tree": {"sha": "old-tree"}}
            if path.endswith("/git/trees"):
                self.assertEqual(payload["tree"], [{"path": "workspace.blood", "mode": "100644",
                                 "type": "blob", "content": 'Workspace { toolchain: "0.0.31" }\n'}])
                return {"sha": "new-tree"}
            if path.endswith("/git/commits"):
                self.assertEqual(payload["parents"], ["base"])
                return {"sha": "commit"}
            if path.endswith("/git/refs"):
                self.assertEqual(payload, {"ref": "refs/heads/blood-upgrade/v0.0.31", "sha": "commit"})
                return {}
            if path.endswith("/pulls"):
                self.assertTrue(payload["draft"])
                self.assertEqual(payload["base"], "main")
                return {"number": 1}
            self.fail(path)

        with patch.dict(os.environ, {"APPROVED": values["digest"], "PATCH": values["patch"]}):
            with patch.object(upgrade, "api", side_effect=fake_api):
                upgrade.publish()
        self.assertEqual(len(calls), 8)

    def test_forbidden_changes(self):
        Path("build.sh").write_text("echo updated\n")
        with self.assertRaisesRegex(ValueError, "outside tracked Blood"):
            upgrade.preview()
        upgrade.run("git", "restore", "--", "build.sh")
        Path("other.blood").write_text("new")
        with self.assertRaisesRegex(ValueError, "newly generated"):
            upgrade.preview()

    def test_wrong_approval_fails_before_remote_call(self):
        with patch.dict(os.environ, {"APPROVED": "0" * 64, "PATCH": "ZGlmZg=="}):
            with patch.object(upgrade, "api", side_effect=AssertionError("unexpected request")):
                with self.assertRaisesRegex(ValueError, "differs from the reviewed digest"):
                    upgrade.publish()

    def test_resume_or_preserve_existing_branch(self):
        upgrade.preview()
        values = dict(line.split("=", 1) for line in self.outputs.read_text().splitlines())
        for state in ("stale", "closed", "foreign", "resume"):
            with self.subTest(state=state):
                upgrade.run("git", "restore", "--source=HEAD", "--staged", "--worktree", "--", "workspace.blood")
                writes = []

                def fake_api(path, payload=None):
                    if payload is not None:
                        writes.append(path.rsplit("/", 1)[-1])
                    if path.endswith("/ref/heads/main"):
                        return {"object": {"sha": "advanced" if state == "stale" else "base"}}
                    if "/pulls?" in path:
                        return [{"state": "closed"}] if state == "closed" else []
                    if path.endswith("/commits/base"):
                        return {"tree": {"sha": "old"}}
                    if path.endswith("/git/trees"):
                        return {"sha": "new"}
                    if "/matching-refs/" in path:
                        return [{"ref": "refs/heads/blood-upgrade/v0.0.31", "object": {"sha": "existing"}}]
                    if path.endswith("/commits/existing"):
                        return {"tree": {"sha": "different" if state == "foreign" else "new"},
                                "parents": [{"sha": "base"}]}
                    if path.endswith("/pulls"):
                        self.assertTrue(payload["draft"])
                        return {"number": 2}
                    self.fail(path)

                with patch.dict(os.environ, {"APPROVED": values["digest"], "PATCH": values["patch"]}):
                    with patch.object(upgrade, "api", side_effect=fake_api):
                        if state in ("stale", "foreign"):
                            with self.assertRaises(ValueError):
                                upgrade.publish()
                        else:
                            upgrade.publish()
                self.assertEqual(writes, {"stale": [], "closed": [], "foreign": ["trees"],
                                          "resume": ["trees", "pulls"]}[state])


if __name__ == "__main__":
    unittest.main()
