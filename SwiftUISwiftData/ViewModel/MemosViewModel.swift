//
//  MemosViewModel.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/04.
//

import SwiftData
import SwiftUI

@Observable
@MainActor
final class MemosViewModel {
    enum MoveMemoValidationError: Error {
        case invalidSource
        case invalidDestination
    }

    enum ActionAlert: Equatable {
        case error
    }

    enum ActionResult: Equatable {
        case none
        case toast(String)
        case alert(ActionAlert, message: String?)
    }

    typealias AuthenticateHandler = @MainActor () async throws -> Bool
    typealias FetchMemosHandler = () throws -> [Memo]

    private(set) var memos: [Memo] = []
    private(set) var filteredMemos: [Memo] = []
    private(set) var keywordsForFiltering: [String] = []

    var filterQuery: String = "" {
        didSet { applyFilter() }
    }

    var filterTags: [Tag] = [] {
        didSet { applyFilter() }
    }

    private(set) var isFiltering = false
    var selection: Set<UUID> = []

    /// 最後の取得に失敗した場合のメッセージ。
    ///
    /// nil なら取得成功状態。
    private(set) var fetchErrorMessage: String?

    @ObservationIgnored
    private let memoRepository: MemoRepository

    @ObservationIgnored
    private let userDefaultsRepository: UserDefaultsRepository

    @ObservationIgnored
    private let authenticateHandler: AuthenticateHandler

    @ObservationIgnored
    private let fetchMemosHandler: FetchMemosHandler

    @ObservationIgnored
    private var memoDuplicateSource: Memo?

    init(
        memoRepository: MemoRepository,
        userDefaultsRepository: UserDefaultsRepository,
        authenticateHandler: @escaping AuthenticateHandler = {
            let result = try await AuthenticationManager.shared.authenticate()
            guard result.success else {
                if let error = result.error {
                    throw error
                }
                throw NSError(
                    domain: "Authentication",
                    code: -1,
                    userInfo: [
                        NSLocalizedDescriptionKey: "Authentication failed."
                    ]
                )
            }
            return true
        },
        fetchMemosHandler: FetchMemosHandler? = nil
    ) {
        self.memoRepository = memoRepository
        self.userDefaultsRepository = userDefaultsRepository
        self.authenticateHandler = authenticateHandler

        if let fetchMemosHandler {
            self.fetchMemosHandler = fetchMemosHandler
        }
        else {
            self.fetchMemosHandler = {
                try memoRepository.memos()
            }
        }

        fetchMemos()
        applyFilter()
        setupNotification()
    }

    // MARK: - Notifications

    private func setupNotification() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleModelContextDidSave(_:)),
            name: ModelContext.didSave,
            object: memoRepository.modelContext
        )
    }

    @objc
    private func handleModelContextDidSave(_ notification: Notification) {
        fetchMemos()
        applyFilter()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Filtering

    private func hasAnyMatch(
        _ memo: Memo,
        keywords: [String],
        tags: [Tag]
    ) -> Bool {
        keywords.contains {
            memo.title.lowercased().contains($0.lowercased())
        }
            || tags.contains {
                memo.tags.contains($0)
            }
    }

    /// タイトルのいずれかのキーワード、またはいずれかのタグに一致するメモを表示する。
    func applyFilter() {
        let trimmed = filterQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let keywords = trimmed.split(separator: " ").map(String.init)
        keywordsForFiltering = keywords

        let active = !trimmed.isEmpty || !filterTags.isEmpty
        isFiltering = active

        guard active else {
            filteredMemos = memos
            return
        }

        filteredMemos = memos.filter {
            hasAnyMatch($0, keywords: keywords, tags: filterTags)
        }
    }

    /// フィルター条件と表示結果を初期状態に戻す。
    func clearFilter() {
        // didSet で applyFilter が走るため、最後に query をクリア。
        filterTags = []
        keywordsForFiltering = []
        isFiltering = false
        filteredMemos = memos
        filterQuery = ""
    }

    private func clearFilterForFetchFailure() {
        filterTags = []
        filterQuery = ""
        keywordsForFiltering = []
        isFiltering = false
        filteredMemos = memos
    }

    /// フィルター条件を設定し、適用後のメモを返す後方互換用のヘルパー。
    func filteredMemos(by keywords: String, and tags: [Tag]) -> [Memo] {
        filterTags = tags
        filterQuery = keywords
        return filteredMemos
    }

    /// 一覧取得を再試行する。
    func retryFetchMemos() {
        fetchMemos()
        applyFilter()
    }

    private func fetchMemos() {
        do {
            let fetched = try fetchMemosHandler()
            memos = fetched
            fetchErrorMessage = nil
        }
        catch {
            // 取得失敗時は直前の一覧データを保持しつつ、
            // フィルター状態を解除して通常画面に戻す。
            clearFilterForFetchFailure()
            fetchErrorMessage = error.localizedDescription
        }
    }

    // MARK: - List State

    /// 編集中はフィルター結果ではなく全メモを表示する。
    func displayedMemos(editMode: EditMode) -> [Memo] {
        editMode.isEditing ? memos : filteredMemos
    }

    func navigationTitle(editMode: EditMode) -> String {
        if editMode.isEditing {
            return "Memos (\(selection.count)/\(memos.count))"
        }
        if isFiltering {
            return "Memos (\(filteredMemos.count)/\(memos.count))"
        }
        return "Memos (\(memos.count))"
    }

    func toggleSelection(for id: UUID) {
        if selection.contains(id) {
            selection.remove(id)
        }
        else {
            selection.insert(id)
        }
    }

    func selectAll() {
        selection = Set(memos.map(\.id))
    }

    func deselectAll() {
        selection.removeAll()
    }

    func selectedMemos() -> [Memo] {
        memos.filter { selection.contains($0.id) }
    }

    /// 編集モードで選択中のメモに保護されたメモが含まれるか。
    var containsProtectedSelectedMemo: Bool {
        selectedMemos().contains { $0.protected }
    }

    /// 親が保持する選択に一覧変更を反映する。
    ///
    /// 編集中でなければ新規メモを選択し、複製時は現在の選択を維持する。
    /// 選択中のメモが削除された場合は選択を解除する。
    func handleMemosChanged(
        oldMemos: [Memo],
        newMemos: [Memo],
        editMode: EditMode,
        currentSelectedMemo: Memo?
    ) -> Memo? {
        switch editMode {
            case .active:
                if newMemos.isEmpty {
                    selection.removeAll()
                }
            case .inactive:
                if let newMemo = newMemos.first(
                    where: { !oldMemos.contains($0) }
                ) {
                    if let memoDuplicateSource,
                        memoDuplicateSource.order + 1 == newMemo.order
                    {
                        self.memoDuplicateSource = nil
                        return currentSelectedMemo
                    }
                    selection.removeAll()
                    return newMemo
                }
                else if newMemos.isEmpty {
                    clearFilter()
                    return nil
                }
                else if let currentSelectedMemo,
                    !newMemos.contains(where: { $0.id == currentSelectedMemo.id })
                {
                    return nil
                }
            default:
                break
        }
        return currentSelectedMemo
    }

    // MARK: - Repository Operations

    /// 複製元を記録して複製し、一覧更新時に現在の選択を維持する。
    ///
    /// 複製に失敗した場合は記録を破棄する。
    func duplicate(_ memo: Memo) throws {
        memoDuplicateSource = memo

        do {
            try memoRepository.duplicate(memo)
        }
        catch {
            memoDuplicateSource = nil
            throw error
        }
    }

    func delete(_ memos: [Memo]) throws {
        try memoRepository.delete(memos)
    }

    /// 移動元と移動先の範囲を検証してから順序を保存する。
    ///
    /// 一覧または移動元が空の場合は何もしない。
    func moveMemo(from source: [Int], to destination: Int) throws {
        let count = memos.count
        guard count > 0 else { return }
        guard !source.isEmpty else { return }

        guard source.allSatisfy({ $0 >= 0 && $0 < count }) else {
            throw MoveMemoValidationError.invalidSource
        }

        guard destination >= 0 && destination <= count else {
            throw MoveMemoValidationError.invalidDestination
        }

        try memoRepository.moveMemo(from: source, to: destination)
    }

    func protect(_ memos: [Memo]) throws {
        try memoRepository.protect(memos)
    }

    func unprotect(_ memos: [Memo]) throws {
        try memoRepository.unprotect(memos)
    }

    // MARK: - UI Actions

    func onDuplicateMemo(_ memo: Memo) -> ActionResult {
        do {
            try duplicate(memo)
            return .toast("Successfully duplicated!")
        }
        catch {
            return .alert(.error, message: error.localizedDescription)
        }
    }

    /// 削除成功時は一覧の選択を解除し、削除対象が詳細選択中ならその選択も解除する。
    ///
    /// 失敗時は現在の詳細選択を維持してエラーを返す。
    func onDeleteMemos(
        _ memosToDelete: [Memo],
        currentSelectedMemo: Memo?
    ) -> (result: ActionResult, newSelectedMemo: Memo?) {
        do {
            try delete(memosToDelete)

            var nextSelectedMemo = currentSelectedMemo
            if let selected = currentSelectedMemo,
                memosToDelete.contains(selected)
            {
                nextSelectedMemo = nil
            }

            deselectAll()
            return (.toast("Successfully deleted!"), nextSelectedMemo)
        }
        catch {
            return (
                .alert(.error, message: error.localizedDescription),
                currentSelectedMemo
            )
        }
    }

    func onMoveMemo(
        from source: IndexSet,
        to destination: Int
    ) -> ActionResult {
        do {
            try moveMemo(from: source.map { $0 }, to: destination)
            return .none
        }
        catch {
            return .alert(.error, message: error.localizedDescription)
        }
    }

    /// 認証に成功した場合のみ保護する。
    ///
    /// 認証結果が偽の場合は何もしない。
    func onProtectMemos(_ memosToProtect: [Memo]) async -> ActionResult {
        do {
            guard try await authenticateHandler() else {
                return .none
            }
            try protect(memosToProtect)
            return .none
        }
        catch {
            return .alert(.error, message: error.localizedDescription)
        }
    }

    /// 認証に成功した場合のみ保護を解除する。
    ///
    /// 認証結果が偽の場合は何もしない。
    func onUnprotectMemos(_ memosToUnprotect: [Memo]) async -> ActionResult {
        do {
            guard try await authenticateHandler() else {
                return .none
            }
            try unprotect(memosToUnprotect)
            return .none
        }
        catch {
            return .alert(.error, message: error.localizedDescription)
        }
    }

    // MARK: - Preferences

    func getTitleLineLimit() -> Int {
        userDefaultsRepository.getTitleLineLimit()
    }

    func getTitleFontSize() -> Float {
        userDefaultsRepository.getTitleFontSize()
    }

    func getTitleLineSpacing() -> Float {
        userDefaultsRepository.getTitleLineSpacing()
    }

    func getShowInfo() -> Bool {
        userDefaultsRepository.getShowInfo()
    }

    // MARK: - Factory

    func makeEditMemoViewModel() -> EditMemoViewModel {
        EditMemoViewModel(
            memoRepository: memoRepository,
            tagRepository: TagRepository(
                modelContext: memoRepository.modelContext
            ),
            userDefaultsRepository: userDefaultsRepository
        )
    }

    func makeFilterMemosViewModel() -> FilterMemosViewModel {
        FilterMemosViewModel(
            tagRepository: TagRepository(
                modelContext: memoRepository.modelContext
            ),
            userDefaultsRepository: userDefaultsRepository
        )
    }

    func makePreviewMemoViewModel(memo: Memo) -> PreviewMemoViewModel {
        PreviewMemoViewModel(
            memo: memo,
            userDefaultsRepository: userDefaultsRepository
        )
    }
}
