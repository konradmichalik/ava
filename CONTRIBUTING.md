# Contributing

## Build from source

```bash
make setup    # XcodeGen, SwiftLint, cmake, ninja, git hooks (first time only)
make build    # builds the native encoders on first run, then a Release build into build/
```

Needs Xcode 16+ and Rust (`rustup`) for the gifski library. The encoders are compiled from pinned tags by `Vendor/build.sh` into `Core/Frameworks/CEncoders.xcframework`, which is git-ignored. Run `make vendor` again after changing `Vendor/`.

<details>
<summary>All Make targets</summary>

```bash
make vendor   # Native encoders
make xcode    # Generate Ava.xcodeproj
make build    # Release build
make run      # Build and launch
make test     # Core and app tests
make cli      # Spike CLI
make lint     # SwiftLint strict
make clean    # Remove build output and the generated project
```

</details>

`project.yml` is the source of truth for the Xcode project; never edit `Ava.xcodeproj` by hand. UI changes follow [docs/design/rules.md](docs/design/rules.md).
