public import InlineSnapshotTesting
@_spi(Internals) import SnapshotTesting
import SwiftDiagnostics
import SwiftOperators
import SwiftParser
import SwiftParserDiagnostics
public import SwiftSyntax
import SwiftSyntaxBuilder
public import SwiftSyntaxMacroExpansion
public import SwiftSyntaxMacros
// swift-linter:disable:next xctest import
// REASON: Point-Free's API takes XCTest's types (XCTestCase, the XCTest observation of record mode); the fork keeps that API.
import XCTest

#if canImport(Testing)
    import Testing
#endif

public func assertMacro(
    _ macros: [String: any Macro.Type]? = nil,
    indentationWidth: Trivia? = nil,
    record: SnapshotTestingConfiguration.Record? = nil,
    of originalSource: () throws -> String,
    diagnostics diagnosedSource: (() -> String)? = nil,
    fixes fixedSource: (() -> String)? = nil,
    expansion expandedSource: (() -> String)? = nil,
    fileID: StaticString = #fileID,
    file filePath: StaticString = #filePath,
    function: StaticString = #function,
    line: UInt = #line,
    column: UInt = #column
) {
    _assertMacro(
        macros?.macroLookup,
        indentationWidth: indentationWidth,
        record: record,
        of: originalSource,
        diagnostics: diagnosedSource,
        fixes: fixedSource,
        expansion: expandedSource,
        fileID: fileID,
        file: filePath,
        function: function,
        line: line,
        column: column
    )
}

#if canImport(SwiftSyntax600)
    public func assertMacro(
        _ macros: [String: MacroSpec],
        indentationWidth: Trivia? = nil,
        record: SnapshotTestingConfiguration.Record? = nil,
        of originalSource: () throws -> String,
        diagnostics diagnosedSource: (() -> String)? = nil,
        fixes fixedSource: (() -> String)? = nil,
        expansion expandedSource: (() -> String)? = nil,
        fileID: StaticString = #fileID,
        file filePath: StaticString = #filePath,
        function: StaticString = #function,
        line: UInt = #line,
        column: UInt = #column
    ) {
        _assertMacro(
            macros,
            indentationWidth: indentationWidth,
            record: record,
            of: originalSource,
            diagnostics: diagnosedSource,
            fixes: fixedSource,
            expansion: expandedSource,
            fileID: fileID,
            file: filePath,
            function: function,
            line: line,
            column: column
        )
    }
#endif

private func _assertMacro(
    _ macros: MacroLookup?,
    indentationWidth: Trivia?,
    record: SnapshotTestingConfiguration.Record?,
    of originalSource: () throws -> String,
    diagnostics diagnosedSource: (() -> String)?,
    fixes fixedSource: (() -> String)?,
    expansion expandedSource: (() -> String)?,
    fileID: StaticString,
    file filePath: StaticString,
    function: StaticString,
    line: UInt,
    column: UInt
) {
    var indentationWidth =
        indentationWidth
        ?? MacroTestingConfiguration.current.indentationWidth
    var macros =
        macros
        ?? MacroTestingConfiguration.current.macros
    var record =
        record
        ?? SnapshotTestingConfiguration.current?.record
    #if canImport(Testing) && swift(<6.1)
        indentationWidth =
            indentationWidth
            ?? Test.current?.indentationWidth
        macros =
            macros
            ?? Test.current?.macros
        record =
            record
            ?? Test.current?.record
    #endif
    _withMacroTesting(indentationWidth: indentationWidth, record: record, macros: macros) {
        guard let macros, !macros.isEmpty else {
            recordIssue(
                """
                No macros configured for this assertion. Pass a mapping to this function, e.g.:

                    assertMacro(["stringify": StringifyMacro.self]) { … }

                Or wrap your assertion using 'withMacroTesting', e.g. in 'invokeTest':

                    class StringifyMacroTests: XCTestCase {
                      override func invokeTest() {
                        withMacroTesting(macros: ["stringify": StringifyMacro.self]) {
                          super.invokeTest()
                        }
                      }
                      …
                    }
                """,
                fileID: fileID,
                filePath: filePath,
                line: line,
                column: column
            )
            return
        }
        do throws(any Swift.Error) {
            var origSourceFile = Parser.parse(source: try originalSource())
            if let foldedSourceFile = try OperatorTable.standardOperators.foldAll(origSourceFile).as(
                SourceFileSyntax.self
            ) {
                origSourceFile = foldedSourceFile
            }

            let origDiagnostics = ParseDiagnosticsGenerator.diagnostics(for: origSourceFile)
            let indentationWidth =
                indentationWidth
                ?? MacroTestingConfiguration.current.indentationWidth
                ?? Trivia(
                    stringLiteral: String(
                        SourceLocationConverter(fileName: "-", tree: origSourceFile).sourceLines
                            .first(where: { $0.first?.isWhitespace == true && $0 != "\n" })?
                            .prefix(while: { $0.isWhitespace })
                            ?? "    "
                    )
                )

            var context = BasicMacroExpansionContext(
                sourceFiles: [
                    origSourceFile: .init(moduleName: "TestModule", fullFilePath: "Test.swift")
                ]
            )
            #if canImport(SwiftSyntax600)
                var expandedSourceFile = origSourceFile.expand(
                    macroSpecs: macros,
                    contextGenerator: { syntax in
                        BasicMacroExpansionContext(
                            sharingWith: context,
                            lexicalContext: syntax.allMacroLexicalContexts()
                        )
                    },
                    indentationWidth: indentationWidth
                )
            #else
                var expandedSourceFile = origSourceFile.expand(
                    macros: macros,
                    in: context,
                    indentationWidth: indentationWidth
                )
            #endif

            var offset = 0

            func anchor(_ diag: Diagnostic) -> Diagnostic {
                let location = context.location(for: diag.position, anchoredAt: diag.node, fileName: "")
                return Diagnostic(
                    node: diag.node,
                    position: AbsolutePosition(utf8Offset: location.offset),
                    message: diag.diagMessage,
                    highlights: diag.highlights,
                    notes: diag.notes,
                    fixIts: diag.fixIts
                )
            }

            var allDiagnostics: [Diagnostic] { origDiagnostics + context.diagnostics }
            if !allDiagnostics.isEmpty || diagnosedSource != nil {
                offset += 1

                let converter = SourceLocationConverter(fileName: "-", tree: origSourceFile)
                let lineCount = converter.location(for: origSourceFile.endPosition).line
                let diagnostics =
                    DiagnosticsFormatter
                    .annotatedSource(
                        context: context,
                        tree: origSourceFile,
                        diags: allDiagnostics.map(anchor),
                        contextSize: lineCount
                    )
                    .description
                    .replacingOccurrences(of: #"(^|\n) *\d* +│ "#, with: "$1", options: .regularExpression)
                    .trimmingCharacters(in: .newlines)

                assertInlineSnapshot(
                    of: diagnostics,
                    as: ._lines,
                    message: """
                        Diagnostic output (\(newPrefix)) differed from expected output (\(oldPrefix)). \
                        Difference: …
                        """,
                    syntaxDescriptor: InlineSnapshotSyntaxDescriptor(
                        deprecatedTrailingClosureLabels: ["matches"],
                        trailingClosureLabel: "diagnostics",
                        trailingClosureOffset: offset
                    ),
                    matches: diagnosedSource,
                    fileID: fileID,
                    file: filePath,
                    function: function,
                    line: line,
                    column: column
                )
            } else if diagnosedSource != nil {
                offset += 1
                assertInlineSnapshot(
                    of: nil,
                    as: ._lines,
                    message: """
                        Diagnostic output (\(newPrefix)) differed from expected output (\(oldPrefix)). \
                        Difference: …
                        """,
                    syntaxDescriptor: InlineSnapshotSyntaxDescriptor(
                        deprecatedTrailingClosureLabels: ["matches"],
                        trailingClosureLabel: "diagnostics",
                        trailingClosureOffset: offset
                    ),
                    matches: diagnosedSource,
                    fileID: fileID,
                    file: filePath,
                    function: function,
                    line: line,
                    column: column
                )
            }

            if !allDiagnostics.isEmpty && allDiagnostics.allSatisfy({ !$0.fixIts.isEmpty }) {
                offset += 1

                let edits =
                    context.diagnostics
                    .flatMap(\.fixIts)
                    .flatMap { $0.changes }
                    .map { $0.edit(in: context) }

                var fixedSourceFile = origSourceFile
                fixedSourceFile = Parser.parse(
                    source: FixItApplier.apply(
                        edits: edits,
                        to: origSourceFile
                    )
                    .description
                )
                if let foldedSourceFile = try OperatorTable.standardOperators.foldAll(fixedSourceFile).as(
                    SourceFileSyntax.self
                ) {
                    fixedSourceFile = foldedSourceFile
                }

                assertInlineSnapshot(
                    of: fixedSourceFile.description.trimmingCharacters(in: .newlines),
                    as: ._lines,
                    message: """
                        Fixed output (\(newPrefix)) differed from expected output (\(oldPrefix)). \
                        Difference: …
                        """,
                    syntaxDescriptor: InlineSnapshotSyntaxDescriptor(
                        trailingClosureLabel: "fixes",
                        trailingClosureOffset: offset
                    ),
                    matches: fixedSource,
                    fileID: fileID,
                    file: filePath,
                    function: function,
                    line: line,
                    column: column
                )

                context = BasicMacroExpansionContext(
                    sourceFiles: [
                        fixedSourceFile: .init(moduleName: "TestModule", fullFilePath: "Test.swift")
                    ]
                )
                #if canImport(SwiftSyntax600)
                    expandedSourceFile = fixedSourceFile.expand(
                        macroSpecs: macros,
                        contextGenerator: { _ in context },
                        indentationWidth: indentationWidth
                    )
                #else
                    expandedSourceFile = fixedSourceFile.expand(
                        macros: macros,
                        in: context,
                        indentationWidth: indentationWidth
                    )
                #endif
            } else if fixedSource != nil {
                offset += 1
                assertInlineSnapshot(
                    of: nil,
                    as: ._lines,
                    message: """
                        Fixed output (\(newPrefix)) differed from expected output (\(oldPrefix)). \
                        Difference: …
                        """,
                    syntaxDescriptor: InlineSnapshotSyntaxDescriptor(
                        trailingClosureLabel: "fixes",
                        trailingClosureOffset: offset
                    ),
                    matches: fixedSource,
                    fileID: fileID,
                    file: filePath,
                    function: function,
                    line: line,
                    column: column
                )
            }

            if !allDiagnostics.contains(where: { $0.diagMessage.severity == .error }) {
                offset += 1
                assertInlineSnapshot(
                    of: expandedSourceFile.description.trimmingCharacters(in: .newlines),
                    as: ._lines,
                    message: """
                        Expanded output (\(newPrefix)) differed from expected output (\(oldPrefix)). \
                        Difference: …
                        """,
                    syntaxDescriptor: InlineSnapshotSyntaxDescriptor(
                        deprecatedTrailingClosureLabels: ["matches"],
                        trailingClosureLabel: "expansion",
                        trailingClosureOffset: offset
                    ),
                    matches: expandedSource,
                    fileID: fileID,
                    file: filePath,
                    function: function,
                    line: line,
                    column: column
                )
            } else if expandedSource != nil {
                offset += 1
                assertInlineSnapshot(
                    of: nil,
                    as: ._lines,
                    message: """
                        Expanded output (\(newPrefix)) differed from expected output (\(oldPrefix)). \
                        Difference: …
                        """,
                    syntaxDescriptor: InlineSnapshotSyntaxDescriptor(
                        deprecatedTrailingClosureLabels: ["matches"],
                        trailingClosureLabel: "expansion",
                        trailingClosureOffset: offset
                    ),
                    matches: expandedSource,
                    fileID: fileID,
                    file: filePath,
                    function: function,
                    line: line,
                    column: column
                )
            }
        } catch {
            recordIssue(
                "Threw error: \(error)",
                fileID: fileID,
                filePath: filePath,
                line: line,
                column: column
            )
        }
    }
}

extension FixIt.Change {
    fileprivate func edit(in expansionContext: BasicMacroExpansionContext) -> SourceEdit {
        switch self {
        case .replace(let oldNode, let newNode):
            let start = expansionContext.position(of: oldNode.position, anchoredAt: oldNode)
            let end = expansionContext.position(of: oldNode.endPosition, anchoredAt: oldNode)
            return SourceEdit(
                range: start..<end,
                replacement: newNode.description
            )

        case .replaceLeadingTrivia(let token, let newTrivia):
            let start = expansionContext.position(of: token.position, anchoredAt: token)
            let end = expansionContext.position(
                of: token.positionAfterSkippingLeadingTrivia,
                anchoredAt: token
            )
            return SourceEdit(
                range: start..<end,
                replacement: newTrivia.description
            )

        case .replaceTrailingTrivia(let token, let newTrivia):
            let start = expansionContext.position(
                of: token.endPositionBeforeTrailingTrivia,
                anchoredAt: token
            )
            let end = expansionContext.position(of: token.endPosition, anchoredAt: token)
            return SourceEdit(
                range: start..<end,
                replacement: newTrivia.description
            )

        #if canImport(SwiftSyntax601)
            case .replaceChild(let replacingChildData):
                let range = replacingChildData.replacementRange
                let start = expansionContext.position(
                    of: range.lowerBound,
                    anchoredAt: replacingChildData.parent
                )
                let end = expansionContext.position(
                    of: range.upperBound,
                    anchoredAt: replacingChildData.parent
                )
                return SourceEdit(
                    range: start..<end,
                    replacement: replacingChildData.newChild.description
                )

            @unknown default:
                unknownSourceEdit()
        #endif
        }
    }
}

extension BasicMacroExpansionContext {
    fileprivate func position(
        of position: AbsolutePosition,
        anchoredAt node: some SyntaxProtocol
    ) -> AbsolutePosition {
        let location = self.location(for: position, anchoredAt: Syntax(node), fileName: "")
        return AbsolutePosition(utf8Offset: location.offset)
    }
}

public func assertMacro(
    _ macros: [any Macro.Type],
    indentationWidth: Trivia? = nil,
    record: SnapshotTestingConfiguration.Record? = nil,
    of originalSource: () throws -> String,
    diagnostics diagnosedSource: (() -> String)? = nil,
    fixes fixedSource: (() -> String)? = nil,
    expansion expandedSource: (() -> String)? = nil,
    fileID: StaticString = #fileID,
    file filePath: StaticString = #filePath,
    function: StaticString = #function,
    line: UInt = #line,
    column: UInt = #column
) {
    assertMacro(
        Dictionary(macros: macros),
        indentationWidth: indentationWidth,
        record: record,
        of: originalSource,
        diagnostics: diagnosedSource,
        fixes: fixedSource,
        expansion: expandedSource,
        fileID: fileID,
        file: filePath,
        function: function,
        line: line,
        column: column
    )
}

@concurrent
public func withMacroTesting<R>(
    indentationWidth: Trivia? = nil,
    record: SnapshotTestingConfiguration.Record? = nil,
    macros: [String: any Macro.Type]? = nil,
    operation: @concurrent () async throws -> R
) async rethrows -> R {
    try await _withMacroTesting(
        indentationWidth: indentationWidth,
        record: record,
        macros: macros?.macroLookup,
        operation: operation
    )
}

#if canImport(SwiftSyntax600)
    @concurrent
    public func withMacroTesting<R>(
        indentationWidth: Trivia? = nil,
        record: SnapshotTestingConfiguration.Record? = nil,
        macros: [String: MacroSpec],
        operation: @concurrent () async throws -> R
    ) async rethrows -> R {
        try await _withMacroTesting(
            indentationWidth: indentationWidth,
            record: record,
            macros: macros,
            operation: operation
        )
    }
#endif

@concurrent
private func _withMacroTesting<R>(
    indentationWidth: Trivia?,
    record: SnapshotTestingConfiguration.Record?,
    macros: MacroLookup?,
    operation: @concurrent () async throws -> R
) async rethrows -> R {
    var configuration = MacroTestingConfiguration.current
    if let indentationWidth { configuration.indentationWidth = indentationWidth }
    if let macros { configuration.macros = macros }
    return try await withSnapshotTesting(record: record) {
        try await MacroTestingConfiguration.$current.withValue(configuration) {
            try await operation()
        }
    }
}

public func withMacroTesting<R>(
    indentationWidth: Trivia? = nil,
    record: SnapshotTestingConfiguration.Record? = nil,
    macros: [String: any Macro.Type]? = nil,
    operation: () throws -> R
) rethrows -> R {
    try _withMacroTesting(
        indentationWidth: indentationWidth,
        record: record,
        macros: macros?.macroLookup,
        operation: operation
    )
}

#if canImport(SwiftSyntax600)
    public func withMacroTesting<R>(
        indentationWidth: Trivia? = nil,
        record: SnapshotTestingConfiguration.Record? = nil,
        macros: [String: MacroSpec],
        operation: () throws -> R
    ) rethrows -> R {
        try _withMacroTesting(
            indentationWidth: indentationWidth,
            record: record,
            macros: macros,
            operation: operation
        )
    }
#endif

private func _withMacroTesting<R>(
    indentationWidth: Trivia?,
    record: SnapshotTestingConfiguration.Record?,
    macros: MacroLookup?,
    operation: () throws -> R
) rethrows -> R {
    var configuration = MacroTestingConfiguration.current
    if let indentationWidth { configuration.indentationWidth = indentationWidth }
    if let macros { configuration.macros = macros }
    return try withSnapshotTesting(record: record) {
        try MacroTestingConfiguration.$current.withValue(configuration) {
            try operation()
        }
    }
}

@concurrent
public func withMacroTesting<R>(
    indentationWidth: Trivia? = nil,
    record: SnapshotTestingConfiguration.Record? = nil,
    macros: [any Macro.Type],
    operation: @concurrent () async throws -> R
) async rethrows -> R {
    try await withMacroTesting(
        indentationWidth: indentationWidth,
        record: record,
        macros: Dictionary(macros: macros),
        operation: operation
    )
}

public func withMacroTesting<R>(
    indentationWidth: Trivia? = nil,
    record: SnapshotTestingConfiguration.Record? = nil,
    macros: [any Macro.Type],
    operation: () throws -> R
) rethrows -> R {
    try withMacroTesting(
        indentationWidth: indentationWidth,
        record: record,
        macros: Dictionary(macros: macros),
        operation: operation
    )
}

extension Snapshotting where Value == String, Format == String {
    fileprivate static var _lines: Snapshotting {
        Snapshotting(
            pathExtension: "txt",
            diffing: Diffing.diff(
                toData: { Data($0.utf8) },
                fromData: { String(decoding: $0, as: UTF8.self) },
                diffV2: { old, new in
                    guard old != new else { return nil }

                    let newLines = new.split(separator: "\n", omittingEmptySubsequences: false)

                    let oldLines = old.split(separator: "\n", omittingEmptySubsequences: false)
                    let difference = newLines.difference(from: oldLines)

                    var result = ""

                    var insertions = [Int: Substring]()
                    var removals = [Int: Substring]()

                    for change in difference {
                        switch change {
                        case .insert(let offset, let element, _):
                            insertions[offset] = element

                        case .remove(let offset, let element, _):
                            removals[offset] = element
                        }
                    }

                    var oldLine = 0
                    var newLine = 0

                    while oldLine < oldLines.count || newLine < newLines.count {
                        if let removal = removals[oldLine] {
                            result += "\(oldPrefix) \(removal)\n"
                            oldLine += 1
                        } else if let insertion = insertions[newLine] {
                            result += "\(newPrefix) \(insertion)\n"
                            newLine += 1
                        } else {
                            result += "\(prefix) \(oldLines[oldLine])\n"
                            oldLine += 1
                            newLine += 1
                        }
                    }

                    let attachment = DiffAttachment.data(Data(result.utf8), name: "difference.patch")
                    return (result, [attachment])
                }
            )
        )
    }
}

internal func macroName(className: String, isExpression: Bool) -> String {
    var name =
        className
        .replacingOccurrences(of: "Macro$", with: "", options: .regularExpression)
    if !name.isEmpty, isExpression {
        var prefix = name.prefix(while: \.isUppercase)
        if prefix.count > 1, name[prefix.endIndex...].first?.isLowercase == true {
            prefix.removeLast()
        }
        name.replaceSubrange(prefix.startIndex..<prefix.endIndex, with: prefix.lowercased())
    }
    return name
}

struct MacroTestingConfiguration {

    var indentationWidth: Trivia? = nil
    var macros: MacroLookup?
}

extension Dictionary where Key == String, Value == any Macro.Type {
    init(macros: [any Macro.Type]) {
        self.init(
            macros.map {
                let name = macroName(
                    className: String(describing: $0),
                    isExpression: $0 is any ExpressionMacro.Type
                )
                return (key: name, value: $0)
            },
            uniquingKeysWith: { _, rhs in rhs }
        )
    }
}

private let oldPrefix = "\u{2212}"
private let newPrefix = "+"
private let prefix = "\u{2007}"

extension MacroTestingConfiguration {
    @TaskLocal static var current = Self()
}

private func unknownSourceEdit(
    file: StaticString = #file,
    line: UInt = #line
) -> Never {
    fatalError("Unknown kind of source edit", file: file, line: line)
}
