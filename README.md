# pointfreeco-swift-macro-testing

The API of Point-Free's [swift-macro-testing](https://github.com/pointfreeco/swift-macro-testing) 0.7.0, over rule.codes. This package and the rule.codes packages it links are under AGPL 3.0 only (`LICENSE.md`); a commercial licence is sold at https://rule.codes.

Code that is written against Point-Free's library builds against this one by changing the package it names. The module is still `MacroTesting`, and Point-Free's own tests pass against it.

| Point-Free's name | What gives it here |
|---|---|
| The inline snapshots that `assertMacro` writes and compares | `InlineSnapshotTesting` of [pointfreeco-swift-snapshot-testing](https://github.com/rule-forks/pointfreeco-swift-snapshot-testing) |
| `assertMacro`, `withMacroTesting`, the `.macros` trait, the expansion and diagnostics it prints | Point-Free's code, over [swift-syntax](https://github.com/swiftlang/swift-syntax): rule.codes has no macro package yet |

```swift
.package(url: "https://github.com/rule-forks/pointfreeco-swift-macro-testing", branch: "main")

.product(name: "MacroTesting", package: "pointfreeco-swift-macro-testing")
```

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for macOS, iOS, tvOS, watchOS and visionOS 27.

No rule.codes package depends on this one.

## License

The names, documentation and the code marked above as Point-Free's are Point-Free's, under the MIT licence in `LICENSE`. This package's own code is under AGPL 3.0 only, in `LICENSE.md`.
