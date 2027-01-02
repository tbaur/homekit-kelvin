# Releasing

[release-please](https://github.com/googleapis/release-please) makes the releases. It reads the commit titles on `main` and works out the version, the changelog, the Git tag, and the GitHub Release. Don't edit those by hand.

There's no app to download. It has to be signed for the device it runs on, so people build it from the tag:

```bash
git fetch --tags
git checkout vX.Y.Z
make install
```

## Flow

1. Open a pull request with a Conventional Commit title. The table in [CONTRIBUTING.md](CONTRIBUTING.md#pull-requests) shows how the title sets the version.
2. If `App/HomeKitSource.swift` changed, run `make install`, set a real light, and save a scene. CI can't test that.
3. When the checks pass, squash-merge the pull request into `main`.
4. release-please opens a Release PR titled `chore(main): release X.Y.Z`, with the new version and the changelog. If you merge more pull requests first, it adds them to the same Release PR.
5. Approve the checks on the Release PR, then merge it. That creates the tag and the GitHub Release.

To choose the version yourself, put `Release-As: X.Y.Z` at the end of the squash commit message.

## Approve the checks on the Release PR

A bot opens the Release PR, so GitHub waits for a person to approve its checks. Press **Approve and run** on the pull request, or do it from the command line:

```bash
sha=$(gh pr view PR --repo tbaur/homekit-kelvin --json headRefOid --jq .headRefOid)
gh api "repos/tbaur/homekit-kelvin/actions/runs?head_sha=$sha" --jq '.workflow_runs[] | select(.conclusion=="action_required" or .status=="action_required") | .id'
gh api -X POST repos/tbaur/homekit-kelvin/actions/runs/RUN_ID/approve
```

You have to approve them again each time release-please updates the Release PR. If you merge without approving, the runs show up as failed, with no jobs in them. Nothing is broken. They just never ran.

## Repository settings

For all this to work, GitHub needs these settings:

- **Rules for `main`:** require a pull request with 0 approvals, require the `Tests passed` check, require linear history, and block force-pushes and deletions. `Tests passed` is green only when `Lint and unit tests` and `Build the app` are. If you add a job to `ci.yml` that has to pass, add it to the `needs` of `tests-passed` too.
- **Merging:** squash merges only, with the pull request title as the commit subject and an empty body. Delete head branches after a merge.
- **Actions > General > Workflow permissions:** choose **Read repository contents and packages permissions**, and turn on **Allow GitHub Actions to create and approve pull requests**. Without the second one, release-please can't open the Release PR.
- **Actions > General > Actions permissions:** if you only allow selected actions, add `googleapis/release-please-action@*`. Without it, the Release workflow won't start.
- **Security:** turn on private vulnerability reporting, because [SECURITY.md](SECURITY.md) sends people there. Turn on secret scanning with push protection too.
