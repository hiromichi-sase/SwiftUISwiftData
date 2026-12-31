//
//  MemoRepository.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/04.
//

import Foundation
import SwiftData

/// メモを表示順に管理し、変更を保存する。
///
/// 変更操作はコンテキストに未保存変更がある場合は実行せず、
/// 変更または保存に失敗した場合はロールバックする。
final class MemoRepository {
    enum RepositoryError: LocalizedError {
        case pendingChanges

        var errorDescription: String? {
            switch self {
                case .pendingChanges:
                    return "Cannot save memos while other unsaved changes exist."
            }
        }
    }

    /// テストでは保存処理を差し替えて、失敗を再現できる。
    typealias SaveHandler = (ModelContext) throws -> Void

    let modelContext: ModelContext

    private let saveHandler: SaveHandler
    private let descriptor = FetchDescriptor<Memo>(
        sortBy: [SortDescriptor(\.order)]
    )

    init(
        modelContext: ModelContext,
        saveHandler: @escaping SaveHandler = { context in
            try context.save()
        }
    ) {
        self.modelContext = modelContext
        self.saveHandler = saveHandler
    }

    /// メモを保存された表示順で取得する。
    @MainActor
    func memos() throws -> [Memo] {
        try modelContext.fetch(descriptor)
    }

    /// 新規メモを末尾に追加し、表示順を振り直して保存する。
    ///
    /// `tags` を指定した場合、コンテキストの未保存変更を確認した後に
    /// 関連付ける。
    func add(_ memo: Memo, tags: [Tag]? = nil) throws {
        try performChanges {
            let now = Date()
            memo.createdAt = now
            memo.updatedAt = now
            memo.order = try memos().count + 1

            modelContext.insert(memo)

            if let tags {
                memo.tags = tags
            }

            try reorder()
        }
    }

    /// タイトル、本文、タグと更新日時を保存する。
    func update(
        _ memo: Memo,
        title: String,
        content: String,
        tags: [Tag]
    ) throws {
        try performChanges {
            memo.title = title
            memo.content = content
            memo.tags = tags
            memo.updatedAt = Date()
        }
    }

    /// タグと保護状態を引き継いだメモを複製元の直後に追加する。
    func duplicate(_ sourceMemo: Memo) throws {
        try performChanges {
            let followingMemos = try memos()
                .filter {
                    $0.order > sourceMemo.order
                }

            for memo in followingMemos {
                memo.order += 1
            }

            let now = Date()
            let newMemo = Memo(
                title: sourceMemo.title,
                content: sourceMemo.content,
                createdAt: now,
                updatedAt: now,
                order: sourceMemo.order + 1,
                protected: sourceMemo.protected
            )

            modelContext.insert(newMemo)
            newMemo.tags = sourceMemo.tags
            try reorder()
        }
    }

    /// メモを削除し、残りの表示順を振り直して保存する。
    func delete(_ memos: [Memo]) throws {
        try performChanges {
            for memo in memos {
                modelContext.delete(memo)
            }
            try reorder()
        }
    }

    /// 表示順のインデックスを指定して移動し、順序を保存する。
    ///
    /// `destination` は移動前の一覧における挿入位置。
    func moveMemo(from source: [Int], to destination: Int) throws {
        try performChanges {
            var ordered = try memos()
            ordered.move(fromOffsets: source, toOffset: destination)
            assignOrder(for: ordered)
        }
    }

    /// 指定したメモを保護状態にして保存する。
    ///
    /// 認証は呼び出し側で行う。
    func protect(_ memos: [Memo]) throws {
        try performChanges {
            for memo in memos {
                memo.protected = true
            }
        }
    }

    /// 指定したメモの保護を解除して保存する。
    ///
    /// 認証は呼び出し側で行う。
    func unprotect(_ memos: [Memo]) throws {
        try performChanges {
            for memo in memos {
                memo.protected = false
            }
        }
    }

    /// 保存に失敗した場合、今回の変更をロールバックする。
    private func performChanges(_ changes: () throws -> Void) throws {
        try ModelContextChanges.perform(
            in: modelContext,
            pendingChangesError: RepositoryError.pendingChanges,
            save: saveHandler,
            changes: changes
        )
    }

    private func reorder() throws {
        assignOrder(for: try memos())
    }

    private func assignOrder(for memos: [Memo]) {
        for (index, memo) in memos.enumerated() {
            memo.order = index + 1
        }
    }
}
