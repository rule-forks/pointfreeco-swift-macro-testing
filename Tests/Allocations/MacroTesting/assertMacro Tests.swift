#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import MacroTesting
    import SwiftSyntaxMacroExpansion
    import SwiftSyntaxMacros
    import Testing

    extension Allocations {
        @Test
        func `assertMacro expands a source with a dictionary of macro types`() {
            // CEILING: swift-syntax parses and expands the source, and the inline snapshot comparison builds its strings and configuration. The count differs by up to four between runs.
            Self.record(
                "assertMacro(_: [String: any Macro.Type]?, indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?, of: () throws -> String, diagnostics: (() -> String)?, fixes: (() -> String)?, expansion: (() -> String)?, fileID: StaticString, file: StaticString, function: StaticString, line: UInt, column: UInt)",
                expected: 239
            ) {
                assertMacro(Fixture.dictionary, record: .never) { "#one" } expansion: { "1" }
            }
        }

        @Test
        func `assertMacro expands a source with an array of macro types`() {
            // CEILING: swift-syntax parses and expands the source, and the inline snapshot comparison builds its strings and configuration. The count differs by up to four between runs.
            Self.record(
                "assertMacro(_: [any Macro.Type], indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?, of: () throws -> String, diagnostics: (() -> String)?, fixes: (() -> String)?, expansion: (() -> String)?, fileID: StaticString, file: StaticString, function: StaticString, line: UInt, column: UInt)",
                expected: 258
            ) {
                assertMacro(Fixture.types, record: .never) { "#one" } expansion: { "1" }
            }
        }

        @Test
        func `assertMacro expands a source with a dictionary of macro specs`() {
            // CEILING: swift-syntax parses and expands the source, and the inline snapshot comparison builds its strings and configuration. The count differs by up to four between runs.
            Self.record(
                "assertMacro(_: [String: MacroSpec], indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?, of: () throws -> String, diagnostics: (() -> String)?, fixes: (() -> String)?, expansion: (() -> String)?, fileID: StaticString, file: StaticString, function: StaticString, line: UInt, column: UInt)",
                expected: 231
            ) {
                assertMacro(Fixture.specs, record: .never) { "#one" } expansion: { "1" }
            }
        }
    }
#endif
