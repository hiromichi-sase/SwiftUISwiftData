//
//  ColorExtensionTests.swift
//  SwiftUISwiftDataTests
//

import SwiftUI
import Testing

@testable import SwiftUISwiftData

@MainActor
struct ColorExtensionTests {
    @Test
    func rgbAndAlpha_preserveHexadecimalComponents() throws {
        let color = try #require("#12ABCF80".color(alpha: true))

        #expect(color.hexString() == "#12ABCF")
        #expect(color.hexString(alpha: true) == "#12ABCF80")
    }

    @Test
    func grayscale_canBeConverted() {
        let cgColor = CGColor(gray: 0.5, alpha: 1)
        let color = Color(cgColor: cgColor)
        let reference = CIColor(cgColor: cgColor)
        let expected = String(
            format: "#%02lX%02lX%02lX",
            lroundf(Float(reference.red) * 255),
            lroundf(Float(reference.green) * 255),
            lroundf(Float(reference.blue) * 255)
        )

        #expect(color.hexString() == expected)
        #expect(color.appropriateTextColor == .black)
    }

    @Test
    func environmentDependentColor_doesNotCrash() {
        let color = Color.primary

        #expect(color.cgColor == nil)
        #expect(color.hexString() == nil)
        #expect(color.appropriateTextColor == .white)
        #expect(color.needsBorder(colorScheme: .dark))
        #expect(!color.needsBorder(colorScheme: .light))
    }

    @Test
    func extendedColor_outsideHexRange_returnsNil() throws {
        let space = try #require(CGColorSpace(name: CGColorSpace.extendedSRGB))
        let cgColor = try #require(CGColor(colorSpace: space, components: [1.5, 0.5, 0, 1]))
        let color = Color(cgColor: cgColor)

        #expect(color.hexString() == nil)
        #expect(color.appropriateTextColor == .white)
    }

    @Test
    func unsupportedColorSpace_returnsNil() throws {
        let space = try #require(CGColorSpace(name: CGColorSpace.genericCMYK))
        let cgColor = try #require(CGColor(colorSpace: space, components: [0, 0, 0, 0, 1]))

        #expect(Color(cgColor: cgColor).hexString() == nil)
    }
}
