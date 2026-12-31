//
//  StringExtension.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/07/16.
//

import SwiftUI

extension String {
    /// RGB または RGBA の16進数文字列を色に変換する。
    ///
    /// - Parameters:
    ///   - colorSpace: 変換に使用する RGB 色空間の名前。
    ///   - alpha: `true` の場合、末尾の２桁をアルファ値として扱う。
    /// - Returns: 変換された色。不正な文字列や色空間の場合は `nil`。
    func color(colorSpace: String = CGColorSpace.sRGB as String, alpha: Bool = false) -> Color? {
        let digit = alpha ? 8 : 6
        let pattern = "^#?[0-9a-fA-F]{\(digit)}\\z"

        guard range(of: pattern, options: .regularExpression) != nil, let value = UInt32(suffix(digit), radix: 16) else {
            return nil
        }
        guard let colorSpace = CGColorSpace(name: colorSpace as CFString) else {
            return nil
        }
        guard colorSpace.model == .rgb, colorSpace.numberOfComponents == 3 else {
            return nil
        }

        let rgb = alpha ? value >> 8 : value
        let red = CGFloat((rgb >> 16) & 0xFF) / 255.0
        let green = CGFloat((rgb >> 8) & 0xFF) / 255.0
        let blue = CGFloat(rgb & 0xFF) / 255.0
        let opacity = alpha ? CGFloat(value & 0xFF) / 255.0 : 1.0

        guard let cgColor = CGColor(colorSpace: colorSpace, components: [red, green, blue, opacity]) else {
            return nil
        }

        return Color(cgColor: cgColor)
    }
}
