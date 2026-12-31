//
//  AttributedStringExtension.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/30.
//

import SwiftUI

extension AttributedString {
    /// 検索文字列に一致する重複しない範囲を順に返す。
    ///
    /// 検索文字列が空の場合は空の配列を返す。
    func ranges<T: StringProtocol>(
        of stringToFind: T,
        options: String.CompareOptions = [],
        locale: Locale? = nil
    ) -> [Range<AttributedString.Index>] {
        guard !stringToFind.isEmpty else { return [] }

        var ranges: [Range<AttributedString.Index>] = []
        var substring = self[self.startIndex ..< self.endIndex]

        while let range = substring.range(of: stringToFind, options: options, locale: locale) {
            ranges.append(range)
            substring = self[range.upperBound...]
        }

        return ranges
    }
}
