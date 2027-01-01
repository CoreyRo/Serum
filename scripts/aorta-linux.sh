# Source from Bash. Only inspect absolute installation paths.
serum_aorta_path() {
    local candidate dir
    local -a dirs
    if [[ -n ${AORTA_BIN:-} ]]; then
        [[ $AORTA_BIN == /* && -f $AORTA_BIN && -x $AORTA_BIN ]] || return 1
        printf '%s\n' "$AORTA_BIN"
        return
    fi
    IFS=: read -ra dirs <<< "${PATH:-}"
    if [[ ${HOME:-} == /* ]]; then dirs=("$HOME/.local/bin" "${dirs[@]}"); fi
    for dir in "${dirs[@]}"; do
        [[ $dir == /* ]] || continue
        candidate=$dir/aorta
        if [[ -f $candidate && -x $candidate ]]; then
            printf '%s\n' "$candidate"
            return
        fi
    done
    return 1
}

serum_aorta_compiler() {
    local report
    report=$(AORTA_NO_UPDATE_CHECK=1 "$1" doctor) || return 1
    python3 -c '
import json, os, re, sys
d = json.load(sys.stdin)
compiler = d.get("executable")
if (d.get("ok") is not True or d.get("aorta") != "0.3.1"
        or not re.match(r"^blood 0\.0\.29(?:\s|$)", d.get("version", ""))
        or not isinstance(compiler, str) or not os.path.isabs(compiler)
        or not os.path.isfile(compiler) or not os.access(compiler, os.X_OK)):
    sys.exit("Expected Aorta 0.3.1 with an absolute Blood 0.0.29 compiler.")
print(compiler)' <<< "$report"
}
