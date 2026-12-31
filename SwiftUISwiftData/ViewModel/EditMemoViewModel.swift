//
//  EditMemoViewModel.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/04.
//

import SwiftUI

@MainActor
@Observable
final class EditMemoViewModel {
    typealias FetchTagsHandler = () throws -> [Tag]

    enum AlertType: Identifiable, Equatable {
        case close
        case error

        var id: Self { self }
    }

    private let memoRepository: MemoRepository
    private let tagRepository: TagRepository
    private let userDefaultsRepository: UserDefaultsRepository
    private let fetchTagsHandler: FetchTagsHandler

    private(set) var memo: Memo?

    var title: String
    var titleToStore: String
    var content: String
    var selectedTags: [Tag]
    private(set) var tags: [Tag] = []
    private(set) var fetchTagsErrorMessage: String?

    var showTitleView = false
    var showSelectTagView = false
    var toastMessage = ""
    var error: (any Error)?
    var currentAlert: AlertType?

    init(
        memo: Memo? = nil,
        memoRepository: MemoRepository,
        tagRepository: TagRepository,
        userDefaultsRepository: UserDefaultsRepository,
        fetchTagsHandler: FetchTagsHandler? = nil
    ) {
        self.memo = memo
        self.memoRepository = memoRepository
        self.tagRepository = tagRepository
        self.userDefaultsRepository = userDefaultsRepository
        self.fetchTagsHandler = fetchTagsHandler ?? { try tagRepository.tags() }

        self.title = memo?.title ?? ""
        self.titleToStore = memo?.title ?? ""
        self.content = memo?.content ?? ""
        self.selectedTags = memo?.tags ?? []
        retryFetchTags()
    }

    // MARK: - Derived

    var navigationTitle: String {
        title
    }

    /// 新規メモでは入力の有無、既存メモではタイトル・本文・タグの変更を判定する。
    ///
    /// タグは表示順で比較する。
    var memoUpdated: Bool {
        guard let memo else {
            return !title.isEmpty || !content.isEmpty || !selectedTags.isEmpty
        }

        return memo.title != title
            || memo.content != content
            || memo.tags.sortedByOrder != selectedTags.sortedByOrder
    }

    /// 変更があり、タイトルの編集画面を開いていない場合に保存できる。
    var canSave: Bool {
        memoUpdated && !showTitleView
    }

    /// タイトルの編集中、タグ取得失敗時、またはタグがない場合はタグ選択を開かない。
    var canOpenTagSelector: Bool {
        !showTitleView && fetchTagsErrorMessage == nil && !tags.isEmpty
    }

    // MARK: - Intents

    /// タグを再取得する。
    ///
    /// 失敗時は既存の一覧を保持してエラーを記録する。
    func retryFetchTags() {
        do {
            tags = try fetchTagsHandler()
            fetchTagsErrorMessage = nil
        }
        catch {
            fetchTagsErrorMessage = error.localizedDescription
        }
    }

    func onTapClose() {
        currentAlert = memoUpdated ? .close : nil
    }

    func onTapRename() {
        showTitleView = true
    }

    func submitRename() {
        showTitleView = false
        title = titleToStore
    }

    func cancelRename() {
        showTitleView = false
        titleToStore = title
    }

    func onTapTag() {
        showSelectTagView = true
    }

    func onReceiveCloseAllPresentedViews() {
        showSelectTagView = false
        showTitleView = false
        currentAlert = nil
    }

    /// メモを新規作成または更新する。
    ///
    /// 失敗時は編集値を保持する。
    func save() {
        if let memo {
            updateMemo(memo)
        }
        else {
            addMemo()
        }
    }

    // MARK: - Factory

    func makeSelectTagViewModel() -> SelectTagViewModel {
        SelectTagViewModel(
            tagRepository: tagRepository,
            userDefaultsRepository: userDefaultsRepository
        )
    }

    // MARK: - UseCases

    private func addMemo() {
        // タグは Repository 内で未保存変更の確認後に関連付ける。
        let newMemo = Memo(title: title, content: content)

        do {
            try memoRepository.add(newMemo, tags: selectedTags)
            memo = newMemo
            toastMessage = "Successfully saved!"
        }
        catch {
            self.error = error
            currentAlert = .error
        }
    }

    private func updateMemo(_ memo: Memo) {
        do {
            try memoRepository.update(
                memo,
                title: title,
                content: content,
                tags: selectedTags
            )
            toastMessage = "Successfully saved!"
        }
        catch {
            // モデルの復元は Repository の rollback() に任せる。
            // title・content・selectedTags は編集値のまま残す。
            self.error = error
            currentAlert = .error
        }
    }

    // MARK: - Preferences

    func getContentFontSize() -> Float {
        userDefaultsRepository.getContentFontSize()
    }

    func getContentLineSpacing() -> Float {
        userDefaultsRepository.getContentLineSpacing()
    }

    func getShowInfo() -> Bool {
        userDefaultsRepository.getShowInfo()
    }
}
