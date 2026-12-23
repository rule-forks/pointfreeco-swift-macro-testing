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

import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacroExpansion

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
