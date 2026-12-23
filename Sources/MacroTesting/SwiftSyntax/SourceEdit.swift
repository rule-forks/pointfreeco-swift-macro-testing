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

public import SwiftSyntax

public struct SourceEdit: Equatable {
    public let range: Range<AbsolutePosition>
    public let replacement: String

    public init(range: Range<AbsolutePosition>, replacement: String) {
        self.range = range
        self.replacement = replacement
    }
}

extension SourceEdit: CustomDebugStringConvertible {
    public var debugDescription: String {
        let hasNewline = replacement.contains { $0.isNewline }
        if hasNewline {
            return #"""
                \#(range.lowerBound.utf8Offset)-\#(range.upperBound.utf8Offset)
                """
                \#(replacement)
                """
                """#
        }
        return "\(range.lowerBound.utf8Offset)-\(range.upperBound.utf8Offset) \"\(replacement)\""
    }
}

extension SourceEdit {

    public var length: SourceLength {
        return SourceLength(utf8Length: range.lowerBound.utf8Offset - range.upperBound.utf8Offset)
    }

    public static func insert(_ newText: String, after node: some SyntaxProtocol) -> SourceEdit {
        return SourceEdit(range: node.endPosition..<node.endPosition, replacement: newText)
    }

    public static func insert(_ newText: String, before node: some SyntaxProtocol) -> SourceEdit {
        return SourceEdit(range: node.position..<node.position, replacement: newText)
    }

    public static func replace(_ node: some SyntaxProtocol, with replacement: String) -> SourceEdit {
        return SourceEdit(range: node.position..<node.endPosition, replacement: replacement)
    }

    public static func remove(_ node: some SyntaxProtocol) -> SourceEdit {
        return SourceEdit(range: node.position..<node.endPosition, replacement: "")
    }
}
