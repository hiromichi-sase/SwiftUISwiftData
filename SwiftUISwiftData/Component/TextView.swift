//
//  TextView.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/05/04.
//

import SwiftUI

/// 複数行のテキストを表示・編集する UITextView のラッパー。
struct TextView: UIViewRepresentable {
    /// 表示・編集するテキスト。
    @Binding
    var text: String
    /// テキストを編集できるかどうか。
    var isEditable: Bool
    /// テキストが空の場合に表示する文字列。
    var defaultText: String?
    var hasLink: Bool
    var contentFontSize: Float
    var contentLineSpacing: Float

    /// 表示内容と書式を指定して生成する。
    /// - Parameters:
    ///   - text: 表示・編集するテキスト。
    ///   - isEditable: テキストを編集できるかどうか。
    ///   - defaultText: テキストが空の場合に表示する文字列。
    ///   - hasLink: リンクなどを検出するかどうか。
    ///   - contentFontSize: テキストのフォントサイズ。
    ///   - contentLineSpacing: テキストの行間。
    init(
        text: Binding<String>,
        isEditable: Bool,
        defaultText: String? = nil,
        hasLink: Bool = false,
        contentFontSize: Float = .zero,
        contentLineSpacing: Float = .zero
    ) {
        _text = text
        self.isEditable = isEditable
        self.defaultText = defaultText
        self.hasLink = hasLink
        self.contentFontSize = contentFontSize
        self.contentLineSpacing = contentLineSpacing
    }

    /// UITextView と SwiftUI の状態を連携するコーディネータを生成する。
    func makeCoordinator() -> Coordinator {
        Coordinator($text)
    }

    /// UITextView を生成し、表示と編集の設定を適用する。
    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.isEditable = isEditable
        textView.dataDetectorTypes = hasLink ? .all : []
        textView.attributedText = attributedText(for: displayText)
        textView.textColor = text.isEmpty ? .secondaryLabel : .label

        return textView
    }

    /// 最新のテキストと表示設定を UITextView に反映する。
    func updateUIView(_ uiView: UITextView, context: Context) {
        let newDisplayText = displayText

        if uiView.text != newDisplayText {
            uiView.attributedText = attributedText(for: newDisplayText)
        }

        uiView.textColor = text.isEmpty ? .secondaryLabel : .label
        uiView.dataDetectorTypes = hasLink ? .all : []
    }

    private var displayText: String {
        if let defaultText, text.isEmpty {
            return defaultText
        }
        return text
    }

    private func attributedText(for value: String) -> NSAttributedString {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = CGFloat(contentLineSpacing)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: CGFloat(contentFontSize)),
            .paragraphStyle: paragraphStyle,
        ]

        return NSAttributedString(string: value, attributes: attributes)
    }
}

/// UITextView の変更を SwiftUI の状態に反映するデリゲート。
final class Coordinator: NSObject, UITextViewDelegate {
    /// 編集内容を反映するバインディング。
    var text: Binding<String>

    /// テキストのバインディングを指定して生成する。
    init(_ text: Binding<String>) {
        self.text = text
    }

    /// 編集されたテキストをバインディングに反映する。
    func textViewDidChange(_ textView: UITextView) {
        text.wrappedValue = textView.text
    }
}
