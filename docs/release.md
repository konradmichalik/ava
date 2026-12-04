# Release process

## Versioning

Ava follows [Semantic Versioning](https://semver.org/). The version lives in `project.yml` as `MARKETING_VERSION`; `Ava/Info.plist` reads it from there.

## Creating a release

1. Bump `MARKETING_VERSION` (and `CURRENT_PROJECT_VERSION` for the build number) in `project.yml`.
2. Commit the bump as the last commit on `main`:

   ```bash
   git add project.yml
   git commit -m "chore: release v0.x.x"
   ```

3. Tag and push:

   ```bash
   git tag v0.x.x
   git push origin main v0.x.x
   ```

4. The `release.yml` workflow then:
   - builds the native encoders and the app for arm64
   - packages `Ava-aarch64-apple-darwin.dmg`
   - creates a GitHub release with generated notes and `checksums.txt`
   - dispatches an update to the [Homebrew tap](https://github.com/konradmichalik/homebrew-tap)

5. Check the release page and the tap, then `brew update && brew install konradmichalik/tap/ava`.

## Prerequisites

- `HOMEBREW_TAP_TOKEN` repository secret with write access to the tap
- An `ava` branch in the tap's `update-cask.yml`. The other apps there build two architectures and send `sha_arm` and `sha_intel`; Ava sends only `sha_arm`, so its cask template has no `on_intel` block and declares `depends_on arch: :arm64`. Without that branch the dispatch succeeds and the tap job fails with an unknown app
- An initial `Casks/ava.rb`; the first dispatch overwrites version and checksum

## Not in place

Notarization. The app is ad-hoc signed, so Gatekeeper warns on first launch. The cask can strip the quarantine attribute in a postflight `xattr` call, as `Casks/beacon.rb` in the tap does.

## Changelog

Release notes are generated from the commit messages between tags, so keep conventional commit prefixes.
