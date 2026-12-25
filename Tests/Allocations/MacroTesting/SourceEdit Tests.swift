#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import MacroTesting
    import SwiftSyntax
    import Testing

    extension Allocations {
        private static let token = TokenSyntax.identifier("x")
        private static let range = AbsolutePosition(utf8Offset: 0)..<AbsolutePosition(utf8Offset: 1)
        private static var edit: MacroTesting.SourceEdit { MacroTesting.SourceEdit(range: range, replacement: "y") }
        private static var edits: [MacroTesting.SourceEdit] { [edit] }

        @Test
        func `a range and its replacement make an edit`() {
            Self.record(
                "SourceEdit.init(range:replacement:)",
                expected: 0
            ) {
                Benchmark.consume(MacroTesting.SourceEdit(range: Self.range, replacement: "y"))
            }
        }

        @Test
        func `an edit describes itself`() {
            Self.record(
                "SourceEdit.debugDescription",
                expected: 0
            ) {
                Benchmark.consume(Self.edit.debugDescription)
            }
        }

        @Test
        func `an edit gives its length`() {
            Self.record(
                "SourceEdit.length",
                expected: 0
            ) {
                Benchmark.consume(Self.edit.length)
            }
        }

        @Test
        func `an insertion after a node makes an edit`() {
            Self.record(
                "SourceEdit.insert(_:after:)",
                expected: 0
            ) {
                Benchmark.consume(MacroTesting.SourceEdit.insert("y", after: Self.token))
            }
        }

        @Test
        func `an insertion before a node makes an edit`() {
            Self.record(
                "SourceEdit.insert(_:before:)",
                expected: 0
            ) {
                Benchmark.consume(MacroTesting.SourceEdit.insert("y", before: Self.token))
            }
        }

        @Test
        func `a replacement of a node makes an edit`() {
            Self.record(
                "SourceEdit.replace(_:with:)",
                expected: 0
            ) {
                Benchmark.consume(MacroTesting.SourceEdit.replace(Self.token, with: "y"))
            }
        }

        @Test
        func `a removal of a node makes an edit`() {
            Self.record(
                "SourceEdit.remove(_:)",
                expected: 0
            ) {
                Benchmark.consume(MacroTesting.SourceEdit.remove(Self.token))
            }
        }

        @Test
        func `an edit is applied to a tree`() {
            Self.record(
                "FixItApplier.apply(edits:to:)",
                expected: 0
            ) {
                Benchmark.consume(FixItApplier.apply(edits: Self.edits, to: Self.token))
            }
        }
    }
#endif
