#!/usr/bin/env bash
# Tests check.sh against a fake `gh` that serves files. Never contacts GitHub.
# Usage: org-settings/test_check.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failed=0

mkdir "$work/bin"
cat >"$work/bin/gh" <<'GH'
#!/usr/bin/env bash
path="${2%%\?*}"
cat "$LIVE/${path//\//_}.json" 2>/dev/null
GH
chmod +x "$work/bin/gh"

# Build a live organization that matches the files.
new_case() {
  dir="$work/$1"
  mkdir "$dir"
  cp -r "$here" "$dir/files"
  live="$dir/live"
  mkdir "$live"
  jq -s 'to_entries | map({id: (.key + 1), name: .value.name})' "$here"/rulesets/*.json >"$live/orgs_o_rulesets.json"
  local n=0 file
  for file in "$here"/rulesets/*.json; do
    n=$((n + 1))
    jq --argjson id "$n" '. + {id: $id} | .conditions.repository_name = {include: ["some-repo"], exclude: []}' \
      "$file" >"$live/orgs_o_rulesets_$n.json"
  done
  jq -s 'map(. + {id: 1, target_type: "organization"}) + [{name: "GitHub recommended", target_type: "global"}]' \
    "$here"/security/*.json >"$live/orgs_o_code-security_configurations.json"
  jq '. + {id: 1, login: "o"}' "$here/organization.json" >"$live/orgs_o.json"
  cp "$here/fork-pr-approval.json" "$live/orgs_o_actions_permissions_fork-pr-contributor-approval.json"
}

edit() { jq "$2" "$1" >"$work/tmp" && mv "$work/tmp" "$1"; }

# expect NAME EXIT TEXT: run the check for the current case.
expect() {
  local out code
  out="$(LIVE="$live" PATH="$work/bin:$PATH" bash "$dir/files/check.sh" o 2>&1)"
  code=$?
  if [[ "$code" == "$2" && "$out" == *"$3"* && "$out" != *some-repo* && "$out" != *secret-name* ]]; then
    echo "ok    $1"
  else
    printf 'FAIL  %s (exit %s, wanted %s and "%s")\n%s\n' "$1" "$code" "$2" "$3" "$out"
    failed=1
  fi
}

new_case same;        expect "everything matches" 0 "MATCHES  organization"
new_case order;       edit "$live/orgs_o_rulesets_1.json" '.rules |= reverse'
                      expect "rules in another order still match" 0 "MATCHES"
new_case changed;     edit "$live/orgs_o_rulesets_1.json" '.rules |= map(select(.type != "deletion"))'
                      expect "a removed rule differs" 1 "DIFFERS  ruleset"
new_case uncovered;   edit "$live/orgs_o_rulesets_1.json" '.conditions.repository_name.include = []'
                      expect "a ruleset covering nothing differs" 1 "covers no repositories"
new_case by_id;       edit "$live/orgs_o_rulesets_1.json" '.conditions |= (del(.repository_name) | .repository_id = {repository_ids: [1]})'
                      expect "a ruleset covering repositories by id matches" 0 "MATCHES"
new_case extra_rule;  edit "$live/orgs_o_rulesets.json" '. + [{id: 9, name: "secret-name"}]'
                      expect "an unrecorded ruleset differs, unnamed" 1 "1 live ruleset(s) with no file"
new_case extra_conf;  edit "$live/orgs_o_code-security_configurations.json" '. + [{name: "secret-name", target_type: "organization"}]'
                      expect "an unrecorded configuration differs, unnamed" 1 "1 live security configuration(s) with no file"
new_case new_key;     edit "$live/orgs_o_code-security_configurations.json" 'map(. + {new_feature: "disabled"})'
                      expect "a live key no file records differs" 1 "new_feature"
new_case bypass;      edit "$dir/files/rulesets/default-branch-minimum.json" 'del(.bypass_actors)'
                      expect "a key missing from a file differs" 1 "bypass_actors"
new_case hidden;      edit "$live/orgs_o.json" 'del(.members_can_delete_repositories)'
                      expect "a field the token cannot see is unread" 2 "UNREAD   organization"
new_case no_access;   rm "$live"/*.json
                      expect "no access is unread" 2 "UNREAD   live ruleset(s) with no file"

exit "$failed"
