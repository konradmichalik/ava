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
- The `ava` branch in the tap's `update-cask.yml` writes `Casks/ava.rb` on every dispatch. The other apps there build two architectures and send `sha_arm` and `sha_intel`; Ava sends only `sha_arm`, so its template has no `on_arm` / `on_intel` blocks and declares `depends_on arch: :arm64` and `depends_on macos: :sequoia`. There is no `Casks/ava.rb` before the first release; the first dispatch creates it
- A public `konradmichalik/ava` repository. Homebrew downloads the DMG anonymously, so release assets of a private repository fail to install

## Not in place

Notarization. The app is ad-hoc signed. The cask clears the quarantine attribute in a postflight `xattr` call, so only a manual DMG install sees the Gatekeeper warning.

## Changelog

Release notes are generated from the commit messages between tags, so keep conventional commit prefixes.
