# Patched stable T3 Code

This branch adds named sidebar groups and independent assistant response font sizing for local macOS builds. When a grouped thread launches a new thread through MCP, the child inherits its named group across projects in the same environment. You can move or remove the child independently afterward.

Use the Node and pnpm versions in `package.json` and the [macOS build prerequisites](docs/operations/00_development.md). Fetch the upstream base tag on a new clone so the build can read its version.

```sh
git fetch https://github.com/pingdotgg/t3code.git tag v0.1.13
pnpm install --frozen-lockfile
./scripts/package-patched-macos.sh --install
```

The command builds and verifies a locally signed app under `release/patched-macos` and installs it as `/Applications/T3 Code (kpurdon).app`. Quit the installed patched app before replacing it. Open the new build from Applications when ready. The app uses the existing patched T3 and Chromium profiles under `~/.local/share/t3code-patches/`. Omit `--install` to build a bundle without installing it.

When updating from inside the running custom app, use `./scripts/package-patched-macos.sh --handoff`. For an already built bundle, use `./scripts/handoff-patched-macos.sh "<built-app-bundle>"`. The detached installer quits T3, installs the signed build, and reopens it. The launcher prints a private temporary directory containing `install.log` and, on completion, `exit-status`. A zero exit status indicates success. The launchd job unregisters itself on success or failure.

The patched build has its own bundle identifier and can coexist with the official app managed by Homebrew. In-app updates are disabled.

## Upgrade to a newer stable release

Fetch the new stable tag and rebase the custom commits in an upgrade branch. Replace
`vX.Y.Z` with the new stable tag and `v0.1.13` with the current base tag if it has changed.

```sh
git fetch https://github.com/pingdotgg/t3code.git tag vX.Y.Z
git switch -c upgrade/vX.Y.Z patched-stable
git rebase --onto vX.Y.Z v0.1.13
pnpm install --frozen-lockfile
./scripts/package-patched-macos.sh --install
```
