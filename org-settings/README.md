# Organization settings

The settings DataCrew repositories share, kept as files so a change is reviewed and can be put back.
GitHub does not read this folder: an organization owner applies a change, and the files record it.

| File | What it sets |
|---|---|
| `rulesets/default-branch-minimum.json` | Default branch: changes need a pull request, no force-push, no deletion |
| `rulesets/default-branch-baseline.json` | The same, and the `ci-ok` check must pass |
| `security/public.json` | Public repositories: secret scanning, push protection, private vulnerability reporting, Dependabot alerts |
| `security/private.json` | Private repositories: Dependabot alerts |
| `organization.json` | Only owners delete repositories or change their visibility |
| `fork-pr-approval.json` | Workflows on outside contributors' pull requests wait for approval |

A repository gets one ruleset: the baseline when it reports `ci-ok`, otherwise the minimum.

## Check

```bash
org-settings/check.sh
```

It only reads, and needs an organization owner's token with the `admin:org` scope. `DIFFERS` means the
file and GitHub disagree: fix whichever is wrong. `UNREAD` means nothing was compared.

## Change

1. Change the file in a pull request and get it reviewed.
2. An owner applies it at
   [organization settings](https://github.com/organizations/datacrew-space/settings), then runs the check.

- The files leave out which repositories a ruleset covers, because this repository is public. An API
  update to a ruleset must send that list too: take it from the live ruleset first.
- The API accepts the two settings in `organization.json` but ignores them on our plan. Set them on the
  Member privileges page.
