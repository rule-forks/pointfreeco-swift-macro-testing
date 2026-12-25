#if (os(macOS) || os(Linux)) && !DEBUG
    import MacroTesting
    import SwiftSyntax
    import SwiftSyntaxMacroExpansion
    import SwiftSyntaxMacros

    struct OneMacro: ExpressionMacro {
        static func expansion(
            of node: some FreestandingMacroExpansionSyntax,
            in context: some MacroExpansionContext
        ) -> ExprSyntax {
            "1"
        }
    }

    enum Fixture {
        static let types: [any Macro.Type] = [OneMacro.self]
        static let dictionary: [String: any Macro.Type] = ["one": OneMacro.self]
        static let specs: [String: MacroSpec] = ["one": MacroSpec(type: OneMacro.self)]
    }
#endif
