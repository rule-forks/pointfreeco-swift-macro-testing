#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import MacroTesting
    import SwiftSyntaxMacroExpansion
    import SwiftSyntaxMacros
    import Testing

    extension Allocations {
        @Test
        func `withMacroTesting runs a operation with an array of macro types`() {
            // CEILING: each macro's name is made from its type's name, and the dictionaries and the task-local configuration built from them.
            Self.record(
                "withMacroTesting(indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?, macros: [any Macro.Type], operation: () throws -> R)",
                expected: 27
            ) {
                Benchmark.consume(withMacroTesting(macros: Fixture.types, operation: { 1 }))
            }
        }

        @Test
        func `withMacroTesting runs an async operation with an array of macro types`() {
            // CEILING: each macro's name is made from its type's name, and the dictionaries and the task-local configuration built from them.
            Self.record(
                "withMacroTesting(indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?, macros: [any Macro.Type], operation: () async throws -> R)",
                expected: 29
            ) {
                Benchmark.consume(await withMacroTesting(macros: Fixture.types, operation: { @concurrent () async -> Int in 1 }))
            }
        }

        @Test
        func `withMacroTesting runs a operation with a dictionary of macro specs`() {
            Self.record(
                "withMacroTesting(indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?, macros: [String: MacroSpec], operation: () throws -> R)",
                expected: 0
            ) {
                Benchmark.consume(withMacroTesting(macros: Fixture.specs, operation: { 1 }))
            }
        }

        @Test
        func `withMacroTesting runs an async operation with a dictionary of macro specs`() {
            // CEILING: the task-local value of the configuration that the operation runs under.
            Self.record(
                "withMacroTesting(indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?, macros: [String: MacroSpec], operation: () async throws -> R)",
                expected: 1
            ) {
                Benchmark.consume(await withMacroTesting(macros: Fixture.specs, operation: { @concurrent () async -> Int in 1 }))
            }
        }
    }
#endif
