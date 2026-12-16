#!/usr/bin/env bash
# Tests gemini-review.sh against a fake agy on PATH. Exits non-zero on the first failure.
# shellcheck disable=SC2016
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
script="$here/gemini-review.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
printf 'sample text\n' >"$tmp/in.txt"

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

# fake_agy BODY: install an agy whose behaviour is BODY (a shell snippet).
fake_agy() {
    printf '#!/usr/bin/env bash\n%s\n' "$1" >"$tmp/bin/agy"
    chmod +x "$tmp/bin/agy"
}

# run_case NAME EXPECTED_CODE [args...]: run the script, check the exit code.
run_case() {
    local name=$1 want=$2 got=0
    shift 2
    PATH="$tmp/bin:/usr/bin:/bin" bash "$script" "$@" >"$tmp/out" 2>"$tmp/err" || got=$?
    [ "$got" -eq "$want" ] || fail "$name: exit $got, wanted $want ($(cat "$tmp/err"))"
}

# no agy at all -> 10
run_case "missing agy" 10 "$tmp/in.txt"

# healthy agy -> 0, prints the answer, uses the mid-tier default model and no --effort
fake_agy 'if [ "$1" = usage ]; then printf "Gemini Models\tWeekly Limit Remaining\t90%%\tx\n"; exit 0; fi
printf "%s\n" "$*" >"'"$tmp"'/args"; echo "No problems found."'
run_case "ok" 0 "$tmp/in.txt"
grep -q "No problems found" "$tmp/out" || fail "ok: answer not printed"
grep -q -- "--model gemini-4-hydrogen-medium" "$tmp/args" || fail "ok: default model not used"
! grep -q -- "--effort" "$tmp/args" || fail "ok: --effort passed by default"
run_case "explicit effort" 0 --effort high "$tmp/in.txt"
grep -q -- "--effort high" "$tmp/args" || fail "effort: not passed when set"
run_case "model override" 0 --model gemini-4-hydrogen-low "$tmp/in.txt"
grep -q -- "--model gemini-4-hydrogen-low" "$tmp/args" || fail "override: model not passed"

# stdin input
printf 'text\n' | PATH="$tmp/bin:/usr/bin:/bin" bash "$script" - >"$tmp/out" 2>&1 || fail "stdin input"

# quota shown as 0% by agy usage -> 12 before any model call
fake_agy 'if [ "$1" = usage ]; then printf "Gemini Models\tFive Hour Limit Remaining\t0%%\tx\n"; exit 0; fi; echo called'
run_case "quota 0%" 12 "$tmp/in.txt"

# failures classified from agy's error text
fake_agy 'if [ "$1" = usage ]; then exit 0; fi; echo "error: not logged in, please sign in" >&2; exit 1'
run_case "signed out" 11 "$tmp/in.txt"
fake_agy 'if [ "$1" = usage ]; then exit 0; fi; echo "RESOURCE_EXHAUSTED: quota exceeded" >&2; exit 1'
run_case "quota error" 12 "$tmp/in.txt"
fake_agy 'if [ "$1" = usage ]; then exit 0; fi; echo "error: model x is not recognized as a known model" >&2; exit 1'
run_case "bad model" 13 --model x "$tmp/in.txt"
fake_agy 'if [ "$1" = usage ]; then exit 0; fi; echo "boom" >&2; exit 1'
run_case "other failure" 14 "$tmp/in.txt"
fake_agy 'if [ "$1" = usage ]; then exit 0; fi; echo "denied" >&2; exit 0'
run_case "empty answer" 14 "$tmp/in.txt"

# usage errors
run_case "no input" 2
run_case "unreadable file" 2 "$tmp/missing.txt"
run_case "unknown option" 2 --bogus "$tmp/in.txt"

echo "gemini-review tests passed"
