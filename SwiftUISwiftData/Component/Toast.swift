//
//  Toast.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/05/31.
//

import SwiftUI

/// 空でないメッセージを画面上部にトースト表示する修飾子。
///
/// トーストは2秒後またはタップ時に消える。
struct Toast: ViewModifier {
    private static let autoDismissDelayNanoseconds: UInt64 = 2_000_000_000

    /// 表示するメッセージ。
    ///
    /// 空の場合は表示しない。
    @Binding
    var message: String
    @State
    private var dismissTask: Task<Void, Never>?

    /// メッセージが空でなければ、コンテンツの上部にトーストを重ねる。
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if !message.isEmpty {
                    toastView
                        .padding(.top, 10)
                        .transition(.opacity)
                }
            }
            .onChange(of: message) { _, newValue in
                scheduleAutoDismissIfNeeded(for: newValue)
            }
            .onAppear {
                scheduleAutoDismissIfNeeded(for: message)
            }
            .onDisappear {
                cancelDismissTask()
            }
            .animation(.linear(duration: 1.0), value: message)
    }

    /// 背景と枠線を付けたトーストの表示内容。
    private var toastView: some View {
        Text(message)
            .multilineTextAlignment(.center)
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .background(.gray.opacity(0.8))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(lineWidth: 5)
                    .fill(.secondary)
            }
            .mask {
                RoundedRectangle(cornerRadius: 10)
            }
            .onTapGesture {
                cancelDismissTask()
                message = ""
            }
    }

    /// 既存の消去予約を取り消し、メッセージが空でなければ新たに予約する。
    private func scheduleAutoDismissIfNeeded(for newValue: String) {
        cancelDismissTask()
        guard !newValue.isEmpty else { return }

        dismissTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: Self.autoDismissDelayNanoseconds)
            if !Task.isCancelled {
                message = ""
            }
        }
    }

    private func cancelDismissTask() {
        dismissTask?.cancel()
        dismissTask = nil
    }
}

extension View {
    func toast(message: Binding<String>) -> some View {
        modifier(Toast(message: message))
    }
}
