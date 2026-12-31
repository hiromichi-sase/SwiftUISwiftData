//
//  MemoRowText.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/23.
//

import SwiftUI

struct MemoRowText: View {
    let memo: Memo
    let titleLineLimit: Int
    let titleFontSize: Float
    let titleLineSpacing: Float
    var keywordsForFiltering: [String] = []

    private var isTitleEmpty: Bool {
        memo.title.isEmpty
    }

    private var displayTitle: AttributedString {
        isTitleEmpty ? AttributedString(CommonString.noTitle) : attributedTitle
    }

    var body: some View {
        Text(displayTitle)
            .foregroundStyle(isTitleEmpty ? .secondary : .primary)
            .lineLimit(titleLineLimit)
            .font(.system(size: CGFloat(titleFontSize)))
            .lineSpacing(CGFloat(titleLineSpacing))
    }

    /// タイトル内の検索キーワードを大文字・小文字を区別せずに強調する。
    ///
    /// 一致する各範囲に太字と背景色を設定する。
    private var attributedTitle: AttributedString {
        var attributedTitle = AttributedString(memo.title)

        for keyword in keywordsForFiltering {
            let ranges = attributedTitle.ranges(of: keyword, options: [.caseInsensitive, .literal])
            for range in ranges {
                attributedTitle[range].font = .system(size: CGFloat(titleFontSize), weight: .bold)
                attributedTitle[range].backgroundColor = .quaternaryLabel
            }
        }

        return attributedTitle
    }
}
