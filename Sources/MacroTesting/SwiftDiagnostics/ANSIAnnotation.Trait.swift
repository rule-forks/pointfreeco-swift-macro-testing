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

extension ANSIAnnotation {
    enum Trait: UInt8 {
        case normal = 0
        case bold = 1
        case underline = 4
    }
}
