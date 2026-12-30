# pointfreeco-swift-macro-testing

A fork of [pointfreeco/swift-macro-testing](https://github.com/pointfreeco/swift-macro-testing) 0.7.0: its API over rule.codes' packages. Not affiliated with pointfreeco.

The original is the work of pointfreeco, under the MIT licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-MIT`). A part of it is under the Apache 2.0 licence (`LICENSE-APACHE`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of Point-Free's [swift-macro-testing](https://github.com/pointfreeco/swift-macro-testing) 0.7.0, over rule.codes.

Code that is written against Point-Free's library builds against this one when its manifest changes the lines below. The module is still `MacroTesting`, and Point-Free's own tests pass against it.

| Point-Free's name | What gives it here |
|---|---|
| The inline snapshots that `assertMacro` writes and compares | `InlineSnapshotTesting` of [pointfreeco-swift-snapshot-testing](https://github.com/rule-forks/pointfreeco-swift-snapshot-testing) |
| `assertMacro`, `withMacroTesting`, the `.macros` trait, the expansion and diagnostics it prints | Point-Free's code, over [swift-syntax](https://github.com/swiftlang/swift-syntax): rule.codes has no macro package yet |

```swift
// Point-Free's package
.package(url: "https://github.com/pointfreeco/swift-macro-testing", from: "0.7.0")
.product(name: "MacroTesting", package: "swift-macro-testing")

// This fork
.package(url: "https://github.com/rule-forks/pointfreeco-swift-macro-testing", branch: "main")
.product(name: "MacroTesting", package: "pointfreeco-swift-macro-testing")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name changes in every product the manifest takes from it. Where another dependency still takes `https://github.com/pointfreeco/swift-macro-testing`, the root package also sets a mirror, and SwiftPM fetches this fork in its place. SwiftPM reads the address with `.git` at its end as another one, so write the address as the other dependency writes it: set the line that fits, or both:

```sh
swift package config set-mirror --original https://github.com/pointfreeco/swift-macro-testing --mirror https://github.com/rule-forks/pointfreeco-swift-macro-testing
swift package config set-mirror --original https://github.com/pointfreeco/swift-macro-testing.git --mirror https://github.com/rule-forks/pointfreeco-swift-macro-testing
```

A dependency that names a version of the upstream then takes this fork's `main` as well, because the root package names that branch. A scratch package on Linux with Swift 6.4.4 proved on 23 December 2026 that these lines build and run a macro test, with and without the mirror.

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27.

No rule.codes package depends on this one.

## Notice

The names, documentation and the code marked above as Point-Free's are Point-Free's, under the MIT licence in `LICENSE-MIT`. Three files under `Sources/MacroTesting` come from Apple's swift-syntax (`DiagnosticsFormatter.swift`, `SourceEdit.swift` and `FixItApplier.swift`), under the Apache 2.0 licence with the Runtime Library Exception in `LICENSE-APACHE`. Their headers say that rule.codes changed them. Each file that comes from the upstream keeps its header.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the MIT licence (`LICENSE-MIT`).
- A part of the original: the Apache 2.0 licence (`LICENSE-APACHE`).
