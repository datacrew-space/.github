#!/usr/bin/env bash
# Compare the live organization settings with the files in this folder. Read-only.
# Usage: org-settings/check.sh [ORG]
# Needs gh and jq, and a token of an organization owner with the admin:org scope.
# Exit 0: everything recorded matches and nothing live is unrecorded. Exit 1: something differs.
# Exit 2: something could not be read. Which repositories a ruleset covers is never compared or
# printed, because this repository is public.
set -uo pipefail

org="${1:-datacrew-space}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
differs=0
unread=0

# Identifiers and timestamps GitHub adds. Any other live key a file lacks counts as a difference.
ignored='["id","node_id","url","html_url","_links","source","source_type","target_type","created_at","updated_at","current_user_can_bypass"]'
sort_rules='if has("rules") then .rules |= sort_by(.type) else . end'

report_unread() { echo "UNREAD   $1"; unread=1; }
report_differs() { echo "DIFFERS  $1"; differs=1; }

# compare LABEL FILE LIVE_JSON [some]
# With "some", only the keys the file has are compared; the live object holds many unrelated settings.
compare() {
  local label="$1" file="$2" live="$3" scope="${4:-every}" got want
  want="$(jq -S "$sort_rules" "$file" 2>/dev/null)"
  # A recorded key the API left out means the token may not see it, so it is unread, not different.
  got="$(jq -eS --slurpfile want "$file" --argjson ignored "$ignored" --arg scope "$scope" "
    . as \$live
    | if (\$want[0] | keys | all(. as \$k | \$live | has(\$k))) then . else empty end
    | if \$scope == \"some\" then with_entries(select(.key as \$k | \$want[0] | has(\$k)))
      else with_entries(select(.key as \$k | \$ignored | index(\$k) | not)) end
    | $sort_rules" <<<"$live" 2>/dev/null)"
  if [[ -z "$want" || -z "$got" ]]; then
    report_unread "$label"
  elif [[ "$got" == "$want" ]]; then
    echo "MATCHES  $label"
  else
    report_differs "$label (< file, > live)"
    diff <(printf '%s\n' "$want" | tr -d '\r') <(printf '%s\n' "$got" | tr -d '\r')
  fi
}

# unrecorded LABEL LIVE_LIST FILE...: count live entries no file names. Their names stay private.
unrecorded() {
  local label="$1" live="$2" names count
  shift 2
  names="$(jq -s 'map(.name)' "$@" 2>/dev/null)"
  count="$(jq -e --argjson names "$names" 'map(select(.name as $n | $names | index($n) | not)) | length' \
    <<<"$live" 2>/dev/null | tr -d '\r')"
  if [[ -z "$count" ]]; then
    report_unread "$label with no file"
  elif [[ "$count" != 0 ]]; then
    report_differs "$count $label with no file"
  fi
}

rulesets="$(gh api "orgs/$org/rulesets?per_page=100" 2>/dev/null)"
unrecorded "live ruleset(s)" "$rulesets" "$here"/rulesets/*.json
for file in "$here"/rulesets/*.json; do
  name="$(jq -r .name "$file" | tr -d '\r')"
  id="$(jq -r --arg n "$name" '.[] | select(.name == $n) | .id' <<<"$rulesets" 2>/dev/null | tr -d '\r')"
  live=""
  [[ -n "$id" ]] && live="$(gh api "orgs/$org/rulesets/$id" 2>/dev/null)"
  compare "ruleset: $name" "$file" "$(jq '.conditions |= {ref_name}' <<<"$live" 2>/dev/null)"
  covers="$(jq '.conditions | del(.ref_name) | [.[] | (.include? // .repository_ids? // []) | length] | add // 0' <<<"$live" 2>/dev/null | tr -d '\r')"
  [[ "$covers" == 0 ]] && report_differs "ruleset: $name covers no repositories"
done

configs="$(gh api "orgs/$org/code-security/configurations?per_page=100" 2>/dev/null)"
own_configs="$(jq 'map(select(.target_type != "global"))' <<<"$configs" 2>/dev/null)"
unrecorded "live security configuration(s)" "$own_configs" "$here"/security/*.json
for file in "$here"/security/*.json; do
  name="$(jq -r .name "$file" | tr -d '\r')"
  live="$(jq --arg n "$name" '.[] | select(.name == $n)' <<<"$own_configs" 2>/dev/null)"
  compare "security configuration: $name" "$file" "$live"
done

compare "organization" "$here/organization.json" "$(gh api "orgs/$org" 2>/dev/null)" some
compare "fork pull request approval" "$here/fork-pr-approval.json" \
  "$(gh api "orgs/$org/actions/permissions/fork-pr-contributor-approval" 2>/dev/null)"

echo "NOT CHECKED  which repositories each ruleset and security configuration covers"
((unread)) && exit 2
exit "$differs"
