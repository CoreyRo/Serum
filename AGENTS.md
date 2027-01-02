# Serum development

Use [the local Aorta skill](.agents/skills/aorta/SKILL.md) first for Blood implementation, diagnosis and review. Each agent working on Windows checks its own Aorta and compiler from the Serum checkout. Use local inspection and verification commands. Keep provider sessions and credentials outside this workflow.

Serum pins Blood 0.0.30. Run workspace checks from the repository root containing `workspace.blood`. Start with the owning manifest under `app/` or `core/` and the tests in the relevant feature folder. Internal folders inherit the package namespace and have no separate manifest. Use Aorta `context` for definitions and callers, `reuse` for existing APIs and `ask` for the local language guide. Use the doctor-reported compiler for exact signatures.

Run the smallest relevant regression first. Before handoff run Aorta `finish` for the workspace and use the platform build script for the application. With concurrent workers, have one owner run the integrated gates to avoid simultaneous builds in a shared checkout. Report each package, actual pass counts, cached results and any remaining platform checks.

On Linux, run the same pinned Blood compiler natively. Check its version, then run `blood check`, `blood lint`, `blood test` from the workspace root and run `bash scripts/build-linux.sh` for the application. Use the [Linux host instructions](.agents/skills/aorta/SKILL.md#linux-host) with a locally built native Aorta when available.

## Native UI changes

Follow the [project UI design and acceptance rules](docs/ui-design.md) before coding and when reviewing native UI changes.

Audit every screenshot before presentation. Independently review the whole screen against the user-approved references, Material Design best practices and app-wide consistency. Check hierarchy, spacing, alignment, typography, colors, component states and clear selection. Reject failures, return specific findings to the owner and require corrected captures before presentation. Record unverified states.

### Workspace width on every screen

Use the full available pane width on every screen, including secondary views. Left-align workspace content and give headers, dividers, grids, lists, previews and action rows consistent side insets. Adapt grid columns to the pane and stack sections at compact widths. Reject fixed workspace width caps, centered content columns and unexplained blank strips on the right. Keep buttons, pickers and other controls compact. Only intentional modals, docks and reading columns may constrain their own width. Keep the surrounding workspace responsive.

Reject screenshots until the whole screen has been checked at both wide and compact widths, including secondary states such as open panels, populated previews, confirmations and empty results. Check both pane edges for alignment, clipping and unused width. Require a width regression test for each affected layout that resizes the pane, verifies content reaches both insets and checks compact reflow without clipping.

## Working on any task

Before starting, inspect the existing implementation and prior project decisions. Establish the agreed scope and observable acceptance criteria from the request. Resolve material ambiguities before changing behavior. Preserve approved behavior, placement and removals unless the request explicitly changes them. Keep speculative changes outside the task.

Give each worker the relevant reference, acceptance criteria, file ownership and existing evidence. Reuse verified findings and test results where the inputs still match. Repeat an investigation or check only when something changed or a coverage gap remains. Report the result, evidence and material blockers succinctly.

For an explicitly requested swarm, check active work and available capacity at every task completion, blocker and CI transition. Immediately dispatch independent ready work across implementation, review, verification and integration. Name an owner and the next unblocking step for each remaining item. Respect worker limits, exclusive file ownership and safety and approval holds. Avoid duplicate work. Before closing, recheck each completion receipt against the integrated revision, including test results, captures and CI status as applicable. Never wait for a user status prompt to follow through.

Automate the checks that establish acceptance. When a dependency is unavailable, use a representative mock where feasible and identify what the mock proves and what remains unverified. Keep corrections to these working rules in this project.
