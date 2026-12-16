# GitHub repository and dependency updates

This is an operational handoff for the intended public repository,
[`9thcirclegames/gp32-devbox`](https://github.com/9thcirclegames/gp32-devbox).
It documents setup and policy; it does not mean the repository settings or
automatic merging are already enabled.

## Before publishing

Create or confirm the empty public repository with `main` as its default
branch. This workspace does not publish or configure remotes automatically.
Check the current remote first; add `origin` only if one is absent:

```
git remote -v
git remote add origin https://github.com/9thcirclegames/gp32-devbox.git
```

Do not replace an existing remote without confirming its destination. Before
the first push, review the complete local history: verify author and committer
emails, upstream patch notices/attribution, and provenance of copied or
modified upstream material. Those checks are pending; do not publish the
unreviewed history or force-push to resolve a mismatch.

## Repository security settings

An administrator should enable the dependency graph and Dependabot alerts in
the repository's **Settings → Code security and analysis** page. Enable
Dependabot security updates and malware alerts where GitHub offers them for
this repository. These settings and availability must be confirmed in GitHub;
local configuration alone does not enable them.

The graph covers dependency sources and transitive relationships only where
GitHub supports the ecosystem and can read the relevant metadata. This repo
uses a dated Docker base-image tag in `docker/Dockerfile`, a pinned GP32emu
commit, and a SHA-pinned GitHub Action. A Dependabot entry for Docker or Actions
does not prove that the dated Docker tag is discoverable or that an Action
SHA has advisory coverage. After publishing, inspect the graph and verify what
it actually recognizes. For measured transitives, use a build-derived SBOM or
snapshot only if GitHub supports its format and ingestion path; track
unsupported inventories manually.

Dependabot security-update PRs are separate from routine version-update PRs;
the routine update cooldown does not delay security PRs. Triage alerts and
security PRs promptly, but keep security PRs under human review and the normal
build/smoke checks. Malware alerts are signals to investigate, not proof that
Dependabot can automatically remediate the issue.

## Version updates and merge policy

A local `.github/dependabot.yml` currently covers Docker at `/docker` and
GitHub Actions at `/`, with weekly groups and an eight-day cooldown for routine
version updates. It also declares separate security-update groups; the
cooldown does not delay those security PRs. The file does not set
`target-branch`, so GitHub uses the repository's default branch: confirm that
`main` is the default branch before relying on this setup. The file must be
published before GitHub can load it, and its presence does not prove that the
dated Docker tag, Action SHA, or dependency graph is recognized. Verify both
update discovery and graph coverage in GitHub; keep unsupported inventories
manual.

Do not enable auto-merge until the effective branch rules and CI have been
verified on `main`. Require the observed CI check **GP32 image and smoke** for
pull requests, require the branch to be up to date, and ensure the required
check cannot be bypassed. Confirm the exact check source/context and a passing
Dependabot PR before using it as a merge guard. Keep workflow/configuration
changes under human review and the CI workflow read-only.

If approved later, use a separate, controlled trusted write job—not broader
permissions on the ordinary pull-request workflow. It should accept only
verified Dependabot version-update PRs, classify each dependency's update as
SemVer major/minor/patch, and require the exact verified check to pass on the
current PR revision. Only after the trusted source, exact check, current-revision
guard, and effective branch protection are verified may the job auto-merge
verified SemVer major, minor, or patch version updates. Keep security PRs,
non-SemVer or unknown updates, and any PR with an unverified source, check, or
branch protection manual. No auto-merge workflow is included or active here;
do not activate one until the required GitHub settings are confirmed.
