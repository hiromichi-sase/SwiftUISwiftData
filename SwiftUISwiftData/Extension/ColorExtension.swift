//
//  ColorExtension.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/07/16.
//

import SwiftUI

extension Color {
    /// 不正なタグ色を表示する際の代替色。
    ///
    /// 保存済みの文字列は変更しない。
    static let invalidTagColorFallback = Color(cgColor: CGColor(red: 0, green: 0, blue: 0, alpha: 1))

    /// 色を16進数文字列に変換する。
    ///
    /// 色を取得できない場合や成分が範囲外の場合は `nil` を返す。
    func hexString(alpha: Bool = false) -> String? {
        guard let components = rgbComponents() else { return nil }

        guard alpha else {
            return String(format: "#%02lX%02lX%02lX", components.red, components.green, components.blue)
        }
        return String(format: "#%02lX%02lX%02lX%02lX", components.red, components.green, components.blue, components.alpha)
    }

    /// 背景色に応じて読みやすい白または黒を返す。
    ///
    /// 参考: [W3C](https://www.w3.org/TR/AERT/#color-contrast)
    var appropriateTextColor: Color {
        // 色の成分を取得できない場合は暫定的に白を使用する。
        guard let components = rgbComponents() else { return .white }
        return ((((components.red * 299) + (components.green * 587) + (components.blue * 114)) / 1000) < 125) ? .white : .black
    }

    /// 色とカラースキームの組み合わせから枠線が必要か判定する。
    ///
    /// ライトモードでは適切な文字色が黒、ダークモードでは白の場合に枠線を付ける。
    func needsBorder(colorScheme: ColorScheme) -> Bool {
        if colorScheme == .light, appropriateTextColor == .black {
            true
        }
        else if colorScheme == .dark, appropriateTextColor == .white {
            true
        }
        else {
            false
        }
    }

    private func rgbComponents() -> (red: Int, green: Int, blue: Int, alpha: Int)? {
        guard let cgColor else { return nil }
        guard let model = cgColor.colorSpace?.model, model == .rgb || model == .monochrome else { return nil }
        let ciColor = CIColor(cgColor: cgColor)

        guard [ciColor.red, ciColor.green, ciColor.blue, ciColor.alpha].allSatisfy({ $0.isFinite && (0 ... 1).contains($0) }) else {
            return nil
        }

        let red = lroundf(Float(ciColor.red) * 255)
        let green = lroundf(Float(ciColor.green) * 255)
        let blue = lroundf(Float(ciColor.blue) * 255)
        let alpha = lroundf(Float(ciColor.alpha) * 255)

        return (red, green, blue, alpha)
    }
}
