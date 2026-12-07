#!/usr/bin/env bash
# Tests for audit.sh with a stub in place of gh. The stub answers `gh api <endpoint>` from
# fixture files named after the endpoint (slashes become underscores):
#   <name>.out  printed on stdout (what the script's --jq expression would produce)
#   <name>.err  printed on stderr, exit 1 (an API error)
# Anything without a fixture answers "Not Found". Run: bash audit.test.sh
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AUDIT="$HERE/audit.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAILED=0

cat >"$TMP/gh" <<'STUB'
#!/usr/bin/env bash
key="$(printf '%s' "$2" | tr '/' '_')"
f="$FIXTURES/$key"
if [ -f "$f.err" ]; then
    cat "$f.err" >&2
    exit 1
fi
if [ -f "$f.out" ]; then
    cat "$f.out"
    exit 0
fi
echo "gh: Not Found (HTTP 404)" >&2
exit 1
STUB
chmod +x "$TMP/gh"
export GH_BIN="$TMP/gh"

# fixture NAME CONTENT: creates $FIXTURES/NAME.out
fixture() {
    printf '%s\n' "$2" >"$FIXTURES/$1.out"
}

new_case() {
    FIXTURES="$TMP/$1"
    export FIXTURES
    mkdir -p "$FIXTURES"
}

expect_line() {
    # expect_line OUTPUT "STATUS ID" -- passes when a line starts with that status and id
    if ! printf '%s\n' "$1" | grep -Eq "^$2 "; then
        echo "FAIL: expected a line starting '$2' in:" >&2
        printf '%s\n' "$1" >&2
        FAILED=1
    fi
}

TAB=$'\t'

# --- A repo that matches the usual suggestions ---------------------------------------
new_case good
fixture repos_o_r "main${TAB}true${TAB}false${TAB}false${TAB}true${TAB}PR_TITLE${TAB}PR_BODY${TAB}enabled${TAB}enabled${TAB}admin"
fixture repos_o_r_rules_branches_main "deletion,non_fast_forward,pull_request,required_status_checks"
fixture repos_o_r_rulesets "7"
fixture repos_o_r_rulesets_7 "0"
fixture repos_o_r_vulnerability-alerts ""
fixture repos_o_r_actions_permissions_workflow "read"
fixture repos_o_r_community_profile "true true true"
out="$(bash "$AUDIT" o/r)"
expect_line "$out" "matches +access"
expect_line "$out" "matches +merge-methods"
expect_line "$out" "matches +squash-message"
expect_line "$out" "matches +delete-branch"
expect_line "$out" "matches +secret-scanning"
expect_line "$out" "matches +ruleset"
expect_line "$out" "matches +required-checks"
expect_line "$out" "choice +bypass"
expect_line "$out" "matches +dependabot-alerts"
expect_line "$out" "matches +actions-permissions"
expect_line "$out" "matches +license"

# --- A repo that differs, with settings the token cannot read ------------------------
new_case weak
fixture repos_o_r "trunk${TAB}true${TAB}true${TAB}false${TAB}false${TAB}COMMIT_OR_PR_TITLE${TAB}COMMIT_MESSAGES${TAB}unknown${TAB}unknown${TAB}write"
fixture repos_o_r_rules_branches_trunk ""
echo "gh: Branch not protected (HTTP 404)" >"$FIXTURES/repos_o_r_branches_trunk_protection.err"
fixture repos_o_r_rulesets ""
fixture repos_o_r_actions_permissions_workflow "write"
fixture repos_o_r_community_profile "true false false"
out="$(bash "$AUDIT" o/r)"
expect_line "$out" "differs +access"
expect_line "$out" "differs +merge-methods"
expect_line "$out" "differs +squash-message"
expect_line "$out" "differs +delete-branch"
expect_line "$out" "unknown +secret-scanning"
expect_line "$out" "differs +ruleset"
expect_line "$out" "unknown +dependabot-alerts"
expect_line "$out" "differs +actions-permissions"
expect_line "$out" "differs +license"
if printf '%s\n' "$out" | grep -Eq '^matches +secret-scanning'; then
    echo "FAIL: a missing security_and_analysis must not read as a match" >&2
    FAILED=1
fi

# --- Bypass actors and the explicit --branch flag ------------------------------------
new_case bypass
fixture repos_o_r "main${TAB}true${TAB}false${TAB}false${TAB}true${TAB}PR_TITLE${TAB}PR_BODY${TAB}enabled${TAB}enabled"
fixture repos_o_r_rules_branches_dev "deletion,non_fast_forward,pull_request"
fixture repos_o_r_rulesets "3 4"
fixture repos_o_r_rulesets_3 "1"
fixture repos_o_r_rulesets_4 "0"
out="$(bash "$AUDIT" o/r --branch dev)"
expect_line "$out" "choice +bypass"
expect_line "$out" "differs +required-checks"
printf '%s\n' "$out" | grep -q 'branch dev' || {
    echo "FAIL: --branch not used" >&2
    FAILED=1
}
printf '%s\n' "$out" | grep -q '1 bypass actor' || {
    echo "FAIL: bypass count not summed" >&2
    FAILED=1
}

# --- Bypass list hidden without write access -----------------------------------------
new_case hidden
fixture repos_o_r "main${TAB}true${TAB}false${TAB}false${TAB}true${TAB}PR_TITLE${TAB}PR_BODY${TAB}enabled${TAB}enabled"
fixture repos_o_r_rules_branches_main "deletion,non_fast_forward,pull_request"
fixture repos_o_r_rulesets "9"
fixture repos_o_r_rulesets_9 "unknown"
out="$(bash "$AUDIT" o/r)"
expect_line "$out" "unknown +bypass"

# --- JSON output ----------------------------------------------------------------------
new_case json
fixture repos_o_r "main${TAB}true${TAB}false${TAB}false${TAB}true${TAB}PR_TITLE${TAB}PR_BODY${TAB}enabled${TAB}enabled"
out="$(bash "$AUDIT" o/r --json)"
case "$out" in
'[{"id":"access","status":"unknown"'*']') ;;
*)
    echo "FAIL: unexpected JSON: $out" >&2
    FAILED=1
    ;;
esac

# --- Why a repo cannot be read: the message names the cause -------------------------------
expect_error() {
    # expect_error GH_ERROR_TEXT EXPECTED_WORDS
    new_case err
    printf '%s\n' "$1" >"$FIXTURES/repos_o_r.err"
    if bash "$AUDIT" o/r >"$TMP/err.out" 2>&1; then
        echo "FAIL: should exit non-zero for: $1" >&2
        FAILED=1
    elif ! grep -q "$2" "$TMP/err.out"; then
        echo "FAIL: expected '$2' for '$1', got:" >&2
        cat "$TMP/err.out" >&2
        FAILED=1
    fi
}
expect_error "To get started with GitHub CLI, please run:  gh auth login" "not signed in"
expect_error "gh: Bad credentials (HTTP 401)" "not signed in"
expect_error "gh: Not Found (HTTP 404)" "Repo not found"
expect_error "gh: Resource not accessible (HTTP 403)" "refused this token"

# --- Errors ---------------------------------------------------------------------------
new_case missing
if bash "$AUDIT" o/r >/dev/null 2>&1; then
    echo "FAIL: an unreadable repo should exit non-zero" >&2
    FAILED=1
fi
for bad in "" "no-slash" "a/b/c" "o/r;rm"; do
    if bash "$AUDIT" "$bad" >/dev/null 2>&1; then
        echo "FAIL: '$bad' should be rejected" >&2
        FAILED=1
    fi
done
if bash "$AUDIT" o/r --branch 'x;y' >/dev/null 2>&1; then
    echo "FAIL: a bad branch name should be rejected" >&2
    FAILED=1
fi
if bash "$AUDIT" o/r --nope >/dev/null 2>&1; then
    echo "FAIL: an unknown flag should be rejected" >&2
    FAILED=1
fi

if [[ "$FAILED" == 0 ]]; then
    echo "audit.test.sh: all checks passed"
fi
exit "$FAILED"
