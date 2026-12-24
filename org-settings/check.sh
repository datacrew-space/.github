#!/usr/bin/env bash
# Compare the live organization settings with the files in this folder. Read-only.
# Usage: org-settings/check.sh [ORG]
# Needs gh and jq, and a token of an organization owner with the admin:org scope.
# Exit 0: all match. Exit 1: at least one differs. Exit 2: at least one could not be read.
set -uo pipefail

org="${1:-datacrew-space}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
differs=0
unread=0

# compare LABEL FILE FILTER LIVE_JSON: FILTER reduces the live JSON to the fields the file records.
compare() {
  local label="$1" file="$2" filter="$3" live="$4" got want
  if ! got="$(jq -eS --slurpfile want "$file" "$filter" <<<"$live" 2>/dev/null)"; then
    echo "UNREAD   $label"
    unread=1
    return
  fi
  want="$(jq -S . "$file")"
  if [[ "$got" == "$want" ]]; then
    echo "MATCHES  $label"
  else
    echo "DIFFERS  $label (< file, > live)"
    diff <(printf '%s\n' "$want" | tr -d '\r') <(printf '%s\n' "$got" | tr -d '\r')
    differs=1
  fi
}

# Keep only the top-level keys the file has. A missing name makes the lookup fail, so it reads as UNREAD.
# shellcheck disable=SC2016 # jq variables, not shell ones
same_keys='. as $live | $want[0] | with_entries(.value = $live[.key])'

rulesets="$(gh api "orgs/$org/rulesets?per_page=100" 2>/dev/null)"
for file in "$here"/rulesets/*.json; do
  name="$(jq -r .name "$file" | tr -d '\r')"
  id="$(jq -r --arg n "$name" '.[] | select(.name == $n) | .id' <<<"$rulesets" 2>/dev/null | tr -d '\r')"
  live=""
  [[ -n "$id" ]] && live="$(gh api "orgs/$org/rulesets/$id" 2>/dev/null)"
  # The repositories a ruleset covers are left out on purpose: this repository is public.
  compare "ruleset: $name" "$file" \
    "select(.id) | .conditions |= {ref_name} | $same_keys" "$live"
done

configs="$(gh api "orgs/$org/code-security/configurations?per_page=100" 2>/dev/null)"
for file in "$here"/security/*.json; do
  name="$(jq -r .name "$file" | tr -d '\r')"
  live="$(jq --arg n "$name" '.[] | select(.name == $n)' <<<"$configs" 2>/dev/null)"
  compare "security configuration: $name" "$file" "select(.id) | $same_keys" "$live"
done

compare "organization" "$here/organization.json" "select(.id) | $same_keys" \
  "$(gh api "orgs/$org" 2>/dev/null)"
compare "fork pull request approval" "$here/fork-pr-approval.json" "select(.approval_policy) | $same_keys" \
  "$(gh api "orgs/$org/actions/permissions/fork-pr-contributor-approval" 2>/dev/null)"

((unread)) && exit 2
exit "$differs"
