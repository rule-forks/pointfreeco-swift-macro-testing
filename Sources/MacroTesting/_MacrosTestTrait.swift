#if canImport(Testing) && compiler(>=6)
    @_spi(Internals) public import SnapshotTesting
    public import SwiftSyntax
    public import SwiftSyntaxMacroExpansion
    public import SwiftSyntaxMacros
    public import Testing

    @_documentation(visibility: private)
    public struct _MacrosTestTrait: SuiteTrait, TestTrait {
        public let isRecursive = true
        let configuration: MacroTestingConfiguration
        let record: SnapshotTestingConfiguration.Record?
    }

    extension Trait where Self == _MacrosTestTrait {
        public static func macros(
            _ macros: [String: any Macro.Type]? = nil,
            indentationWidth: Trivia? = nil,
            record: SnapshotTestingConfiguration.Record? = nil
        ) -> Self {
            _MacrosTestTrait(
                configuration: MacroTestingConfiguration(
                    indentationWidth: indentationWidth,
                    macros: macros?.macroLookup
                ),
                record: record
            )
        }

        #if canImport(SwiftSyntax600)
            public static func macros(
                _ macros: [String: MacroSpec],
                indentationWidth: Trivia? = nil,
                record: SnapshotTestingConfiguration.Record? = nil
            ) -> Self {
                _MacrosTestTrait(
                    configuration: MacroTestingConfiguration(
                        indentationWidth: indentationWidth,
                        macros: macros
                    ),
                    record: record
                )
            }
        #endif

        public static func macros(
            _ macros: [any Macro.Type]?,
            indentationWidth: Trivia? = nil,
            record: SnapshotTestingConfiguration.Record? = nil
        ) -> Self {
            _MacrosTestTrait(
                configuration: MacroTestingConfiguration(
                    indentationWidth: indentationWidth,
                    macros: macros.map { Dictionary(macros: $0).macroLookup }
                ),
                record: record
            )
        }
    }

    #if swift(>=6.1)
        @_documentation(visibility: private)
        extension _MacrosTestTrait: TestScoping {
            public func provideScope(
                for test: Test,
                testCase: Test.Case?,
                performing function: @Sendable @concurrent () async throws -> Void
            ) async throws {
                try await MacroTestingConfiguration.$current.withValue(configuration) {
                    try await SnapshotTestingConfiguration.$current.withValue(
                        SnapshotTestingConfiguration(record: record, diffTool: nil)
                    ) {
                        try await function()
                    }
                }
            }
        }
    #else
        extension Test {
            var indentationWidth: Trivia? {
                for trait in traits.reversed() {
                    if let indentationWidth = (trait as? _MacrosTestTrait)?.configuration.indentationWidth {
                        return indentationWidth
                    }
                }
                return nil
            }

            var macros: MacroLookup? {
                for trait in traits.reversed() {
                    if let macros = (trait as? _MacrosTestTrait)?.configuration.macros {
                        return macros
                    }
                }
                return nil
            }

            var record: SnapshotTestingConfiguration.Record? {
                for trait in traits.reversed() {
                    if let macros = (trait as? _MacrosTestTrait)?.record {
                        return macros
                    }
                }
                return nil
            }
        }
    #endif
#endif
