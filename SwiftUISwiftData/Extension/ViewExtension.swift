//
//  ViewExtension.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/07/24.
//

import SwiftUI

private struct ViewDidLoadModifier: ViewModifier {
    @State
    private var didLoad = false
    private let action: (() -> Void)?

    init(perform action: (() -> Void)? = nil) {
        self.action = action
    }

    func body(content: Content) -> some View {
        content.onAppear {
            guard !didLoad else { return }
            didLoad = true
            action?()
        }
    }
}

extension View {
    /// このビューの状態が保持されている間、初回表示時に一度だけ処理を実行する。
    func onLoad(perform action: (() -> Void)? = nil) -> some View {
        modifier(ViewDidLoadModifier(perform: action))
    }

    /// 条件が真の場合のみビューに変換を適用する。
    @ViewBuilder
    func `if`<Content: View>(
        _ condition: Bool,
        transform: (Self) -> Content
    ) -> some View {
        if condition {
            transform(self)
        }
        else {
            self
        }
    }
}
