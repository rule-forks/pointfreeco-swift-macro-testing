#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import MacroTesting
    import SwiftSyntaxMacroExpansion
    import SwiftSyntaxMacros
    import Testing

    extension Allocations {
        @Test
        func `Trait.macros makes a trait from a dictionary of macro types`() {
            // CEILING: the dictionary of macro specs the trait keeps.
            Self.record(
                "Trait.macros(_: [String: any Macro.Type]?, indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?)",
                expected: 1
            ) {
                Benchmark.consume(_MacrosTestTrait.macros(Fixture.dictionary))
            }
        }

        @Test
        func `Trait.macros makes a trait from an array of macro types`() {
            // CEILING: each macro's name is made from its type's name, and the two dictionaries the trait keeps.
            Self.record(
                "Trait.macros(_: [any Macro.Type]?, indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?)",
                expected: 27
            ) {
                Benchmark.consume(_MacrosTestTrait.macros(Fixture.types))
            }
        }

        @Test
        func `Trait.macros makes a trait from a dictionary of macro specs`() {
            Self.record(
                "Trait.macros(_: [String: MacroSpec], indentationWidth: Trivia?, record: SnapshotTestingConfiguration.Record?)",
                expected: 0
            ) {
                Benchmark.consume(_MacrosTestTrait.macros(Fixture.specs))
            }
        }

        @Test
        func `_MacrosTestTrait provides its scope to a test`() throws {
            let test = try #require(Test.current)
            let trait = _MacrosTestTrait.macros(Fixture.dictionary)
            // CEILING: the task-local value of the configuration that the scope binds.
            Self.record(
                "_MacrosTestTrait.provideScope(for:testCase:performing:)",
                expected: 1
            ) {
                do {
                    try await trait.provideScope(for: test, testCase: nil) {}
                } catch {
                    Issue.record(error)
                }
            }
        }
    }
#endif
