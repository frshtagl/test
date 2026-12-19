#!/usr/bin/env bash
# Dispatches an unsigned Android SDK 36 release AAB, never publishes it.
set -euo pipefail

readonly REPO='frshtagl/test'
readonly WEB="https://github.com/${REPO}"
readonly WORKFLOW='godot-android-release-aab.yml'
readonly REF='main'

usage() {
  cat <<'EOF'
Usage: scripts/trigger-arena-zero-aab.sh VERSION_CODE VERSION_NAME [--expect-sha SHA] [--dispatch [--download DIR]]

Reads the latest Arena Zero main commit and prints the Android SDK 36 build plan.
Add --dispatch to queue the unsigned AAB in GitHub Actions (requires gh auth).
Use --expect-sha FULL_SHA to reject an unexpected main revision. The exact
returned Actions run is checked against the planned SHA before a URL is
accepted or an artifact downloaded. --download DIR also waits for success.
Nothing is signed, merged, uploaded to Google Play, or published by this script.
EOF
}

die() { printf '%s\n' "$*" >&2; exit 1; }
if [[ ${1:-} == '--help' || ${1:-} == '-h' ]]; then usage; exit; fi
(( $# >= 2 )) || { usage >&2; exit 2; }
VERSION_CODE=$1
VERSION_NAME=$2
shift 2
DO_DISPATCH=false
EXPECTED_SHA=''
DOWNLOAD=''
while (( $# )); do
  case "$1" in
    --dispatch) DO_DISPATCH=true; shift ;;
    --download)
      (( $# >= 2 )) && [[ -n "$2" && "$2" != --* && -z "$DOWNLOAD" ]] || die 'Provide one destination directory after --download.'
      DOWNLOAD=$2
      shift 2
      ;;
    --expect-sha)
      (( $# >= 2 )) && [[ -z "$EXPECTED_SHA" ]] || die 'Provide one full SHA after --expect-sha.'
      [[ "$2" =~ ^[0-9a-f]{40}$ ]] || die 'Expected SHA must contain exactly 40 lowercase hexadecimal characters.'
      EXPECTED_SHA=$2
      shift 2
      ;;
    *) die "Unknown option: $1" ;;
  esac
done
[[ "$VERSION_CODE" =~ ^[1-9][0-9]{0,9}$ ]] && (( VERSION_CODE <= 2100000000 )) ||
  die 'Version code must be an integer from 1 to 2100000000.'
[[ "$VERSION_NAME" =~ ^[0-9][0-9A-Za-z._+-]{0,39}$ ]] || die 'Invalid Android version name.'
[[ -z "$DOWNLOAD" || "$DO_DISPATCH" == true ]] || die '--download requires --dispatch.'
command -v git >/dev/null || die 'Git is required.'
HEAD_LINE=$(git ls-remote --exit-code --refs "${WEB}.git" "refs/heads/${REF}")
[[ "$HEAD_LINE" != *$'\n'* ]] || die 'Ambiguous remote main ref.'
IFS=$'\t' read -r SHA REMOTE_REF <<<"$HEAD_LINE"
[[ "$SHA" =~ ^[0-9a-f]{40}$ && "$REMOTE_REF" == "refs/heads/${REF}" ]] || die 'Remote did not return an exact main commit.'
[[ -z "$EXPECTED_SHA" || "$SHA" == "$EXPECTED_SHA" ]] ||
  die "Remote main is $SHA, not $EXPECTED_SHA. Nothing was dispatched."

printf 'Repo: %s\nRef: %s\nCommit: %s\nVersion: %s (%s)\nAndroid compile/target SDK: 36\nMinimum SDK: 24 (unchanged)\nSigning: unsigned\n' \
  "$REPO" "$REF" "$SHA" "$VERSION_NAME" "$VERSION_CODE"
if [[ "$DO_DISPATCH" == false ]]; then
  printf 'Dry run. Add --dispatch to queue this build.\n'
  exit 0
fi

command -v gh >/dev/null || die 'GitHub CLI (gh) is required to dispatch.'
gh auth status --hostname github.com >/dev/null 2>&1 || die 'Authenticate GitHub CLI first: gh auth login'
command -v python3 >/dev/null || die 'Python 3 is required to validate the returned run.'
# GitHub API 2026-03-10 returns the new run ID directly. Do not search for an
# approximate run by name/time or retry an ambiguous dispatch.
PAYLOAD=$(python3 -c '
import json, sys
print(json.dumps({"ref": "main", "inputs": {
    "version_code": sys.argv[1], "version_name": sys.argv[2], "sign_release": "false"
}}))
' "$VERSION_CODE" "$VERSION_NAME")
RESPONSE=$(gh api --method POST --hostname github.com \
  --header 'Accept: application/vnd.github+json' \
  --header 'X-GitHub-Api-Version: 2026-03-10' \
  "repos/$REPO/actions/workflows/$WORKFLOW/dispatches" --input - <<<"$PAYLOAD") ||
  die 'Dispatch was not confirmed. Check Actions before retrying.'
RUN_ID=$(python3 -c '
import json, sys
try:
    rid=json.load(sys.stdin)["workflow_run_id"]
    assert type(rid) is int and rid > 0
except (KeyError, ValueError, TypeError, AssertionError):
    raise SystemExit("GitHub did not return an exact run ID; check Actions before retrying.")
print(rid)
' <<<"$RESPONSE")

RUN_JSON=''
for _ in {1..10}; do
  if RUN_JSON=$(gh api --hostname github.com "repos/$REPO/actions/runs/$RUN_ID" 2>/dev/null); then break; fi
  sleep 2
done
[[ -n "$RUN_JSON" ]] || die "Run $RUN_ID was queued, but its source is not yet verifiable. No artifact was accepted."
RUN_URL=$(python3 -c '
import json, sys
sha, run, repo = sys.argv[1:]
r = json.load(sys.stdin)
if (str(r.get("id")) != run or r.get("event") != "workflow_dispatch"
        or r.get("head_branch") != "main" or r.get("head_sha") != sha
        or r.get("path") not in (
            ".github/workflows/godot-android-release-aab.yml",
            ".github/workflows/godot-android-release-aab.yml@main",
            ".github/workflows/godot-android-release-aab.yml@refs/heads/main")):
    raise SystemExit(f"Run {run} does not match planned workflow/ref/commit {sha}; no artifact was accepted.")
url = f"https://github.com/{repo}/actions/runs/{run}"
if r.get("html_url") != url:
    raise SystemExit(f"Run {run} URL does not match the requested repository.")
print(url)
' "$SHA" "$RUN_ID" "$REPO" <<<"$RUN_JSON")
printf 'Queued exact commit %s (run %s):\n%s\n' "$SHA" "$RUN_ID" "$RUN_URL"
if [[ -n "$DOWNLOAD" ]]; then
  gh run watch "$RUN_ID" --repo "$REPO" --exit-status
  gh run download "$RUN_ID" --repo "$REPO" --name "arena-zero-aab-v${VERSION_CODE}-${SHA}" --dir "$DOWNLOAD"
fi
