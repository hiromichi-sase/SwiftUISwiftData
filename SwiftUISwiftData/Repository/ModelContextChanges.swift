//
//  ModelContextChanges.swift
//  SwiftUISwiftData
//

import SwiftData

enum ModelContextChanges {
    /// 未保存変更がない場合に変更を適用して保存する。
    ///
    /// 未保存変更がある場合は処理せず、変更または保存に失敗した場合はロールバックする。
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
