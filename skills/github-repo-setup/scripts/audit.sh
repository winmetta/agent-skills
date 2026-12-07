#!/usr/bin/env bash
# Read-only audit of a GitHub repository's settings, for the github-repo-setup skill.
#
# Usage: audit.sh OWNER/NAME [--branch BRANCH] [--json]
#   --branch  branch whose rules to read (default: the repo's default branch)
#   --json    print a JSON array of {id, status, detail} instead of a table
#
# Needs the GitHub CLI (gh), signed in. It only makes GET requests and prints no credentials.
# Each check is reported as one of:
#   matches  the setting is what the skill usually suggests
#   differs  the setting is different (not necessarily wrong: the user decides)
#   choice   a setting the user decides, shown with its value
#   unknown  GitHub did not let this token read it (a missing value is NOT "off")
# It also reports your access level on the repo ("access"): changing settings needs admin, and
# without it several settings read as unknown. A signed-out gh, a bad token or a repo the token
# cannot see stops the audit with a message that says which.
# Exit status: 0 = audit ran, 2 = bad usage or the repo could not be read at all.
# Compatible with the bash 3.2 that ships with macOS. GH_BIN overrides the gh command (tests).
set -euo pipefail

GH_BIN="${GH_BIN:-gh}"
RESULTS=""
API_OUT=""
API_ERR=""

usage() {
    echo "usage: audit.sh OWNER/NAME [--branch BRANCH] [--json]" >&2
}

die() {
    echo "audit.sh: $*" >&2
    exit 2
}

# Run a read-only `gh api` call. Sets API_OUT and API_ERR and returns gh's status.
api() {
    local errfile status=0
    errfile="$(mktemp)"
    API_OUT="$("$GH_BIN" api "$@" 2>"$errfile")" || status=$?
    API_ERR="$(cat "$errfile")"
    rm -f "$errfile"
    return "$status"
}

# explain_read_error TEXT: says why the repo could not be read, from gh's error text.
explain_read_error() {
    case "$1" in
    *"gh auth login"* | *"HTTP 401"* | *"Bad credentials"* | *"not logged in"* | *"authentication"*)
        echo "gh is not signed in, or its token is invalid or expired. Run: gh auth login (then gh auth status)."
        ;;
    *"HTTP 403"*)
        echo "GitHub refused this token (HTTP 403): no access to the repo, a missing scope, or a rate limit. Run: gh auth status. $(first_line "$1")"
        ;;
    *"HTTP 404"*)
        echo "Repo not found, or this account cannot see it (a private repo shows as not found). Check the name and the signed-in account: gh auth status."
        ;;
    *)
        echo "cannot read the repo: $(first_line "$1")"
        ;;
    esac
}

first_line() {
    printf '%s\n' "$1" | head -n 1
}

# record ID STATUS DETAIL
record() {
    RESULTS="${RESULTS}$(printf '%s\t%s\t%s' "$1" "$2" "$3")"$'\n'
}

has_type() {
    case ",$1," in
    *",$2,"*) return 0 ;;
    *) return 1 ;;
    esac
}

scan_status() {
    # scan_status ID VALUE: maps GitHub's enabled/disabled/unknown to a result.
    case "$2" in
    enabled) record "$1" matches "enabled" ;;
    disabled) record "$1" differs "disabled" ;;
    *) record "$1" unknown "not returned (needs admin access, or the plan does not include it)" ;;
    esac
}

# check_access LEVEL: the signed-in account's role on the repo.
check_access() {
    case "$1" in
    admin) record access matches "admin: can read and change every repo setting" ;;
    maintain) record access differs "maintain: some settings (security features, rulesets) may need admin to read or change" ;;
    write | triage | read) record access differs "$1: can read most settings but cannot change them; an admin has to apply any suggestion" ;;
    *) record access unknown "the API did not report your role; run: gh auth status" ;;
    esac
}

check_repo_settings() {
    local default_branch squash merge rebase delete_branch sq_title sq_msg secret push level methods
    api "repos/$REPO" --jq '[.default_branch, (.allow_squash_merge|tostring), (.allow_merge_commit|tostring), (.allow_rebase_merge|tostring), (.delete_branch_on_merge|tostring), (.squash_merge_commit_title // "null"), (.squash_merge_commit_message // "null"), (.security_and_analysis.secret_scanning.status // "unknown"), (.security_and_analysis.secret_scanning_push_protection.status // "unknown"), ((.permissions // {}) | if .admin then "admin" elif .maintain then "maintain" elif .push then "write" elif .triage then "triage" elif .pull then "read" else "unknown" end)] | @tsv' ||
        die "$(explain_read_error "$API_ERR")"
    IFS=$'\t' read -r default_branch squash merge rebase delete_branch sq_title sq_msg secret push level <<<"$API_OUT"
    check_access "${level:-unknown}"
    [[ -n "$BRANCH" ]] || BRANCH="$default_branch"

    methods=""
    [[ "$squash" == "true" ]] && methods="squash"
    [[ "$merge" == "true" ]] && methods="${methods:+$methods, }merge commit"
    [[ "$rebase" == "true" ]] && methods="${methods:+$methods, }rebase"
    if [[ "$methods" == "squash" ]]; then
        record merge-methods matches "squash only"
    else
        record merge-methods differs "allowed: ${methods:-none}"
    fi

    if [[ "$sq_title" == "PR_TITLE" && "$sq_msg" == "PR_BODY" ]]; then
        record squash-message matches "title from the PR title, message from the PR description"
    else
        record squash-message differs "title=$sq_title, message=$sq_msg"
    fi

    if [[ "$delete_branch" == "true" ]]; then
        record delete-branch matches "branches are deleted after merge"
    else
        record delete-branch differs "merged branches are kept"
    fi

    scan_status secret-scanning "$secret"
    scan_status push-protection "$push"
}

check_classic_protection() {
    if api "repos/$REPO/branches/$BRANCH/protection" --jq '.url'; then
        record ruleset matches "classic branch protection is on for $BRANCH (no ruleset)"
    elif printf '%s' "$API_ERR" | grep -qi 'not protected'; then
        record ruleset differs "no ruleset or branch protection on $BRANCH"
    else
        record ruleset unknown "$(first_line "$API_ERR")"
    fi
}

check_rules() {
    local types missing contexts approvals
    if ! api "repos/$REPO/rules/branches/$BRANCH" --jq '[.[].type] | join(",")'; then
        record ruleset unknown "$(first_line "$API_ERR")"
        return 0
    fi
    types="$API_OUT"
    if [[ -z "$types" ]]; then
        check_classic_protection
        return 0
    fi

    missing=""
    has_type "$types" deletion || missing="${missing:+$missing, }deletion"
    has_type "$types" non_fast_forward || missing="${missing:+$missing, }non_fast_forward"
    has_type "$types" pull_request || missing="${missing:+$missing, }pull_request"
    if [[ -z "$missing" ]]; then
        record ruleset matches "blocks deletion and force pushes, requires a pull request"
    else
        record ruleset differs "active rules: $types; not present: $missing"
    fi

    if has_type "$types" required_status_checks; then
        contexts=""
        if api "repos/$REPO/rules/branches/$BRANCH" --jq '[.[] | select(.type=="required_status_checks") | .parameters.required_status_checks[].context] | join(",")'; then
            contexts="$API_OUT"
        fi
        record required-checks matches "requires: ${contexts:-unknown}"
    else
        record required-checks differs "no required status check"
    fi

    if has_type "$types" pull_request; then
        approvals=""
        if api "repos/$REPO/rules/branches/$BRANCH" --jq '[.[] | select(.type=="pull_request") | .parameters.required_approving_review_count] | .[0] // "none"'; then
            approvals="$API_OUT"
        fi
        record approvals choice "${approvals:-unknown} required approving review(s)"
    fi
}

check_bypass() {
    local ids id count total=0 unknown=0
    if ! api "repos/$REPO/rulesets" --jq '[.[] | select(.enforcement=="active") | .id] | map(tostring) | join(" ")'; then
        record bypass unknown "$(first_line "$API_ERR")"
        return 0
    fi
    ids="$API_OUT"
    [[ -n "$ids" ]] || return 0
    for id in $ids; do
        if api "repos/$REPO/rulesets/$id" --jq '.bypass_actors | if . == null then "unknown" else length | tostring end'; then
            count="$API_OUT"
            if [[ "$count" == "unknown" ]]; then
                unknown=1
            else
                total=$((total + count))
            fi
        else
            unknown=1
        fi
    done
    if [[ "$unknown" == 1 ]]; then
        record bypass unknown "bypass actors are only shown with write access to rulesets"
    elif [[ "$total" == 0 ]]; then
        record bypass choice "no bypass actors: administrators follow the rules too"
    else
        record bypass choice "$total bypass actor(s): they can skip the rules"
    fi
}

check_dependabot() {
    if api "repos/$REPO/vulnerability-alerts"; then
        record dependabot-alerts matches "enabled"
    else
        record dependabot-alerts unknown "$(first_line "$API_ERR") (404 can mean not enabled or no admin access)"
    fi
}

check_actions() {
    if api "repos/$REPO/actions/permissions/workflow" --jq '.default_workflow_permissions'; then
        if [[ "$API_OUT" == "read" ]]; then
            record actions-permissions matches "the workflow token is read-only by default"
        else
            record actions-permissions differs "the workflow token defaults to: $API_OUT"
        fi
    else
        record actions-permissions unknown "$(first_line "$API_ERR")"
    fi
}

# present ID true|false
present() {
    if [[ "$2" == "true" ]]; then
        record "$1" matches "present"
    else
        record "$1" differs "missing"
    fi
}

check_community() {
    local readme license pr_template
    if api "repos/$REPO/community/profile" --jq '[(.files.readme != null), (.files.license != null), (.files.pull_request_template != null)] | map(tostring) | join(" ")'; then
        read -r readme license pr_template <<<"$API_OUT"
        present readme "$readme"
        present license "$license"
        present pr-template "$pr_template"
    else
        record community-files unknown "$(first_line "$API_ERR")"
    fi
}

json_escape() {
    printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

print_text() {
    local id status detail
    printf 'Audit of %s (branch %s), read-only\n\n' "$REPO" "$BRANCH"
    while IFS=$'\t' read -r id status detail; do
        [[ -n "$id" ]] || continue
        printf '%-8s %-20s %s\n' "$status" "$id" "$detail"
    done <<<"$RESULTS"
    printf '\n"differs" and "choice" lines are suggestions to discuss, not failures.\n'
    printf '"unknown" means this token could not read the setting; it does not mean the setting is off.\n'
    printf 'Not covered here: files in the checkout (justfile, lefthook.yml, workflows, dependabot.yml).\n'
}

print_json() {
    local id status detail sep=""
    printf '['
    while IFS=$'\t' read -r id status detail; do
        [[ -n "$id" ]] || continue
        printf '%s{"id":"%s","status":"%s","detail":"%s"}' "$sep" "$id" "$status" "$(json_escape "$detail")"
        sep=","
    done <<<"$RESULTS"
    printf ']\n'
}

main() {
    REPO=""
    BRANCH=""
    local format=text
    while [[ $# -gt 0 ]]; do
        case "$1" in
        --branch)
            [[ $# -ge 2 ]] || {
                usage
                exit 2
            }
            BRANCH="$2"
            shift 2
            ;;
        --json)
            format=json
            shift
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        -*)
            usage
            exit 2
            ;;
        *)
            [[ -z "$REPO" ]] || {
                usage
                exit 2
            }
            REPO="$1"
            shift
            ;;
        esac
    done
    [[ "$REPO" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || {
        usage
        exit 2
    }
    if [[ -n "$BRANCH" && ! "$BRANCH" =~ ^[A-Za-z0-9._/-]+$ ]]; then
        die "unsupported characters in the branch name"
    fi

    check_repo_settings
    check_rules
    check_bypass
    check_dependabot
    check_actions
    check_community

    if [[ "$format" == json ]]; then
        print_json
    else
        print_text
    fi
}

main "$@"
