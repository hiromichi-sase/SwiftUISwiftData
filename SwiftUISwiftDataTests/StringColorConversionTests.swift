//
//  StringColorConversionTests.swift
//  SwiftUISwiftDataTests
//

import SwiftUI
import Testing

@testable import SwiftUISwiftData

@MainActor
struct StringColorConversionTests {
    @Test(arguments: ["#12aBcF", "12aBcF"])
    func rgb_validString_preservesComponents(value: String) throws {
        let color = try #require(value.color())
        #expect(color.hexString() == "#12ABCF")
        #expect(color.hexString(alpha: true) == "#12ABCFFF")
    }

    @Test(arguments: ["#0123aB80", "0123aB80"])
    func rgba_validString_preservesComponents(value: String) throws {
        let color = try #require(value.color(alpha: true))
        #expect(color.hexString(alpha: true) == "#0123AB80")
    }

    @Test(arguments: ["", "#", "#123", "#12345", "#1234567", "#12345678", "#12345G", "##123456", " #123456", "#123456\n", "#１２３４５６"])
    func rgb_invalidString_returnsNil(value: String) {
        #expect(value.color() == nil)
    }

    @Test(arguments: ["", "#123456", "#123456789", "#1234567G", "#12345678\n"])
    func rgba_invalidString_returnsNil(value: String) {
        #expect(value.color(alpha: true) == nil)
    }

    @Test
    func colorSpace_acceptsRGBAndRejectsUnsupportedSpaces() {
        #expect("#123456".color(colorSpace: CGColorSpace.displayP3 as String) != nil)
        #expect("#123456".color(colorSpace: "invalid color space") == nil)
        #expect("#123456".color(colorSpace: CGColorSpace.genericGrayGamma2_2 as String) == nil)
        #expect("#123456".color(colorSpace: CGColorSpace.genericCMYK as String) == nil)
    }

    @Test
    func invalidTagColorFallback_isOpaqueBlack() {
        #expect(Color.invalidTagColorFallback.hexString(alpha: true) == "#000000FF")
        #expect(Color.invalidTagColorFallback.appropriateTextColor == .white)
    }
}
