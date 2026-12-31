//
//  ModelContextChanges.swift
//  SwiftUISwiftData
//

import SwiftData

enum ModelContextChanges {
    /// 他の未保存変更を巻き戻さないよう、処理前にコンテキストを確認する。
    static func perform(
        in context: ModelContext,
        pendingChangesError: any Error,
        save: (ModelContext) throws -> Void,
        changes: () throws -> Void
    ) throws {
        guard !context.hasChanges else {
            throw pendingChangesError
        }

        do {
            try changes()
            try save(context)
        }
        catch {
            context.rollback()
            throw error
        }
    }
}
