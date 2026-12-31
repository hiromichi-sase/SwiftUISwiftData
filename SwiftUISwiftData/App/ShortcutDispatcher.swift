//
//  ShortcutDispatcher.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/10/16.
//

import Foundation
import UIKit

/// アプリのショートカットを画面操作の通知に変換する。
enum ShortcutDispatcher {
    private static let closeThenOpenDelay: TimeInterval = 0.3

    /// 対応するショートカットを処理し、処理できた場合は `true` を返す。
    ///
    /// 新規メモの場合は表示中の画面を閉じた後、遅延して作成画面を開く。
    static func handle(shortcutItem: UIApplicationShortcutItem) -> Bool {
        guard let shortcut = AppShortcut(item: shortcutItem) else { return false }

        switch shortcut {
            case .addMemo:
                postOnMain(.closeAllPresentedViewsFromShortcut)
                postOnMain(.openAddMemoFromShortcut, delay: closeThenOpenDelay)
                return true
        }
    }

    private static func postOnMain(_ name: Notification.Name, delay: TimeInterval = .zero) {
        if delay == .zero {
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: name, object: nil)
            }
        }
        else {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                NotificationCenter.default.post(name: name, object: nil)
            }
        }
    }
}
