// ===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2023 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
// ===----------------------------------------------------------------------===//
//
// Changed by rule.codes from the original. The changes are in the history of this repository.

public import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacroExpansion

extension Sequence where Element == Range<Int> {
    fileprivate func mergingOverlappingRanges() -> [Range<Int>] {
        var result: [Range<Int>] = []

        var prior: Range<Int>? = nil
        for range in self {
            guard let priorRange = prior else {
                prior = range
                continue
            }

            precondition(priorRange.lowerBound <= range.lowerBound)
            if priorRange.overlaps(range) {
                let lower = priorRange.lowerBound
                let upper = Swift.max(priorRange.upperBound, range.upperBound)
                prior = lower..<upper
                continue
            }

            result.append(priorRange)
            prior = range
        }

        if let priorRange = prior {
            result.append(priorRange)
        }
        return result
    }
}

struct DiagnosticsFormatter {

    private struct AnnotatedSourceLine {
        var diagnostics: [Diagnostic]
        var sourceString: String

        var suffixText: String

        var isFreeOfAnnotations: Bool {
            return diagnostics.isEmpty && suffixText.isEmpty
        }
    }

    let contextSize: Int

    let colorize: Bool

    init(contextSize: Int = 2, colorize: Bool = false) {
        self.contextSize = contextSize
        self.colorize = colorize
    }

    static func annotatedSource(
        tree: some SyntaxProtocol,
        diags: [Diagnostic],
        context: BasicMacroExpansionContext,
        contextSize: Int = 2,
        colorize: Bool = false
    ) -> String {
        let formatter = DiagnosticsFormatter(contextSize: contextSize, colorize: colorize)
        return formatter.annotatedSource(tree: tree, diags: diags, context: context)
    }

    private func colorizeSourceLine(
        _ annotatedLine: AnnotatedSourceLine,
        lineNumber: Int,
        tree: some SyntaxProtocol,
        sourceLocationConverter slc: SourceLocationConverter
    ) -> String {
        guard colorize, !annotatedLine.diagnostics.isEmpty else {
            return annotatedLine.sourceString
        }

        let highlightRanges: [Range<Int>] = annotatedLine.diagnostics.map {
            $0.highlights
        }.joined().compactMap { highlight -> Range<Int>? in
            if highlight.root != Syntax(tree) {
                return nil
            }

            let startLoc = highlight.startLocation(converter: slc, afterLeadingTrivia: true)
            let startLine = startLoc.line

            let startColumn: Int
            if startLine < lineNumber {
                startColumn = 1
            } else if startLine == lineNumber {
                startColumn = startLoc.column
            } else {
                return nil
            }

            let endLoc = highlight.endLocation(converter: slc, afterTrailingTrivia: false)
            let endLine = endLoc.line

            let endColumn: Int
            if endLine > lineNumber {
                endColumn = annotatedLine.sourceString.count
            } else if endLine == lineNumber {
                endColumn = endLoc.column
            } else {
                return nil
            }

            if startColumn == endColumn {
                return nil
            }

            return startColumn..<endColumn
        }.sorted { lhs, rhs in
            lhs.lowerBound < rhs.lowerBound
        }.mergingOverlappingRanges()

        let sourceStringUTF8 = annotatedLine.sourceString.utf8
        let highlightIndexRanges: [Range<String.Index>] = highlightRanges.map { highlightRange in
            let startIndex = sourceStringUTF8.index(
                sourceStringUTF8.startIndex,
                offsetBy: highlightRange.lowerBound - 1
            )
            let endIndex = sourceStringUTF8.index(startIndex, offsetBy: highlightRange.count)
            return startIndex..<endIndex
        }

        var resultSourceString: String = ""
        let annotation = ANSIAnnotation.sourceHighlight
        let sourceString = annotatedLine.sourceString
        var sourceIndex = sourceString.startIndex
        for highlightRange in highlightIndexRanges {
            resultSourceString += sourceString[sourceIndex..<highlightRange.lowerBound]

            let highlightString = String(sourceString[highlightRange])
            resultSourceString += annotation.applied(to: highlightString)

            sourceIndex = highlightRange.upperBound
        }

        resultSourceString += sourceString[sourceIndex...]
        return resultSourceString
    }

    func annotatedSource(
        fileName: String?,
        tree: some SyntaxProtocol,
        diags: [Diagnostic],
        context: BasicMacroExpansionContext,
        indentString: String,
        suffixTexts: [AbsolutePosition: String],
        sourceLocationConverter: SourceLocationConverter? = nil
    ) -> String {
        let slc =
            sourceLocationConverter ?? SourceLocationConverter(fileName: fileName ?? "", tree: tree)

        var annotatedSourceLines = [AnnotatedSourceLine]()

        let diagsByLine = Dictionary(grouping: diags) { diag in
            diag.location(converter: slc).line
        }

        for (sourceLineIndex, sourceLine) in slc.sourceLines.enumerated() {
            let diagsForLine = diagsByLine[sourceLineIndex + 1] ?? []
            let suffixText = suffixTexts.compactMap { position, text in
                if slc.location(for: position).line == (sourceLineIndex + 1) {
                    return text
                }

                return nil
            }.joined()

            annotatedSourceLines.append(
                AnnotatedSourceLine(
                    diagnostics: diagsForLine,
                    sourceString: sourceLine,
                    suffixText: suffixText
                )
            )
        }

        let rangesToPrint = annotatedSourceLines.enumerated().compactMap { lineIndex, sourceLine -> Range<Int>? in
            let lineNumber = lineIndex + 1
            if !sourceLine.isFreeOfAnnotations {
                return unsafe Range<Int>(
                    uncheckedBounds: (lower: lineNumber - contextSize, upper: lineNumber + contextSize + 1)
                )
            }
            return nil
        }

        var annotatedSource = ""

        if let fileName {
            let header = colorizeBufferOutline("===")
            let firstLine =
                1
                + (annotatedSourceLines.enumerated().first { _, sourceLine in
                    !sourceLine.isFreeOfAnnotations
                }?.offset ?? 0)

            annotatedSource.append("\(indentString)\(header) \(fileName):\(firstLine) \(header)\n")
        }

        var hasLineBeenSkipped = false

        var pendingRanges = rangesToPrint.mergingOverlappingRanges()[...]

        let maxNumberOfDigits = String(annotatedSourceLines.count).count

        for (lineIndex, annotatedLine) in annotatedSourceLines.enumerated() {
            let lineNumber = lineIndex + 1
            pendingRanges = pendingRanges.drop { $0.upperBound <= lineNumber }
            guard pendingRanges.first?.contains(lineNumber) == true else {
                hasLineBeenSkipped = true
                continue
            }

            let lineNumberString = String(lineNumber)
            let leadingSpaces = String(repeating: " ", count: maxNumberOfDigits - lineNumberString.count)
            let linePrefix = "\(leadingSpaces)\(colorizeBufferOutline("\(lineNumberString) │")) "

            if hasLineBeenSkipped && !annotatedSource.isEmpty {
                let lineMissingInfoLine =
                    indentString + String(repeating: " ", count: maxNumberOfDigits)
                    + " \(colorizeBufferOutline("┆"))"
                annotatedSource.append("\(lineMissingInfoLine)\n")
            }
            hasLineBeenSkipped = false

            annotatedSource.append(indentString)

            annotatedSource.append(linePrefix)
            annotatedSource.append(
                colorizeSourceLine(
                    annotatedLine,
                    lineNumber: lineNumber,
                    tree: tree,
                    sourceLocationConverter: slc
                )
            )

            if annotatedSource.last != "\n" {
                annotatedSource.append("\n")
            }

            let columnsWithDiagnostics = Set(
                annotatedLine.diagnostics.map { $0.location(converter: slc).column }
            )
            let diagsPerColumn = Dictionary(grouping: annotatedLine.diagnostics) { diag in
                diag.location(converter: slc).column
            }.sorted { lhs, rhs in
                lhs.key > rhs.key
            }

            let preMessagePrefix =
                indentString + String(repeating: " ", count: maxNumberOfDigits) + " "
                + colorizeBufferOutline("│")
            for (column, diags) in diagsPerColumn {
                var preMessage = preMessagePrefix
                for c in 0..<column {
                    if columnsWithDiagnostics.contains(c) {
                        preMessage.append("│")
                    } else {
                        preMessage.append(" ")
                    }
                }

                if let underlines = diags.underlineHighlights(
                    sourceString: annotatedLine.sourceString,
                    lineNumber: lineNumber,
                    column: column,
                    context: context
                ) {
                    annotatedSource.append("\(preMessagePrefix)\(underlines)\n")
                }
                for diag in diags.dropLast(1) {
                    annotatedSource.append("\(preMessage)├─ \(colorizeIfRequested(diag.diagMessage))\n")
                    for fixIt in diag.fixIts {
                        annotatedSource.append("\(preMessage)│  ✏️ \(fixIt.message.message)\n")
                    }
                }
                if let last = diags.last {
                    annotatedSource.append("\(preMessage)╰─ \(colorizeIfRequested(last.diagMessage))\n")
                    for fixIt in last.fixIts {
                        annotatedSource.append("\(preMessage)   ✏️ \(fixIt.message.message)\n")
                    }
                }
            }

            annotatedSource.append(annotatedLine.suffixText)
            if annotatedSource.last != "\n" {
                annotatedSource.append("\n")
            }
        }
        return annotatedSource
    }

    func annotatedSource(
        tree: some SyntaxProtocol,
        diags: [Diagnostic],
        context: BasicMacroExpansionContext
    ) -> String {
        return annotatedSource(
            fileName: nil,
            tree: tree,
            diags: diags,
            context: context,
            indentString: "",
            suffixTexts: [:]
        )
    }

    private func colorizeIfRequested(_ message: any DiagnosticMessage) -> String {
        switch message.severity {
        case .error:
            let annotation = ANSIAnnotation(color: .red, trait: .bold)
            return colorizeIfRequested("🛑 \(message.message)", annotation: annotation)

        case .warning:
            let color = ANSIAnnotation(color: .yellow)
            let prefix = colorizeIfRequested("⚠️ ", annotation: color.withTrait(.bold))

            return prefix + colorizeIfRequested(message.message, annotation: color)

        default:
            let color = ANSIAnnotation(color: .default, trait: .bold)
            let prefix = colorizeIfRequested("ℹ️ ", annotation: color)
            return prefix + message.message
        }
    }

    private func colorizeIfRequested(
        _ text: String,
        annotation: ANSIAnnotation
    ) -> String {
        guard colorize, !text.isEmpty else {
            return text
        }

        return annotation.applied(to: text)
    }

    func colorizeBufferOutline(_ text: String) -> String {
        colorizeIfRequested(text, annotation: .bufferOutline)
    }
}

struct ANSIAnnotation {
    enum Color: UInt8 {
        case normal = 0
        case black = 30
        case red = 31
        case green = 32
        case yellow = 33
        case blue = 34
        case magenta = 35
        case cyan = 36
        case white = 37
        case `default` = 39
    }

    enum Trait: UInt8 {
        case normal = 0
        case bold = 1
        case underline = 4
    }

    var color: Color
    var trait: Trait

    var code: String {
        "\u{001B}[\(trait.rawValue);\(color.rawValue)m"
    }

    init(color: Color, trait: Trait = .normal) {
        self.color = color
        self.trait = trait
    }

    func withTrait(_ trait: Trait) -> Self {
        return ANSIAnnotation(color: self.color, trait: trait)
    }

    func applied(to message: String) -> String {
        return "\(code)\(message)\(ANSIAnnotation.normal.code)"
    }

    static var normal: ANSIAnnotation {
        self.init(color: .normal, trait: .normal)
    }

    static var bufferOutline: ANSIAnnotation {
        ANSIAnnotation(color: .cyan, trait: .normal)
    }

    static var sourceHighlight: ANSIAnnotation {
        ANSIAnnotation(color: .default, trait: .underline)
    }
}
