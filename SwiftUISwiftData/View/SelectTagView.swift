//
//  SelectTagView.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/07/16.
//

import SwiftData
import SwiftUI

struct SelectTagView: View {
    @State
    private var viewModel: SelectTagViewModel

    @Environment(\.isPresented)
    private var isPresented
    @Environment(\.dismiss)
    private var dismiss
    @Binding
    private var selectedTags: [Tag]
    @State
    private var editMode: EditMode = .active
    @State
    private var selection: Set<UUID> = []
    @State
    private var isPresentedModally = false
    @State
    private var didInitializeSelection = false
    @State
    private var path = NavigationPath()

    /// 外部から Repository を注入してビューを生成する。
    init(
        selectedTags: Binding<[Tag]>,
        tagRepository: TagRepository,
        userDefaultsRepository: UserDefaultsRepository
    ) {
        self.init(
            selectedTags: selectedTags,
            viewModel: SelectTagViewModel(
                tagRepository: tagRepository,
                userDefaultsRepository: userDefaultsRepository
            )
        )
    }

    /// 外部で生成した ViewModel を使用する。
    init(
        selectedTags: Binding<[Tag]>,
        viewModel: SelectTagViewModel
    ) {
        _selectedTags = selectedTags
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack {
                if let message = viewModel.fetchTagsErrorMessage {
                    VStack(spacing: 12) {
                        Text("Unable to load tags")
                            .font(.headline)
                        Text(message)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            viewModel.retryFetchTags()
                        }
                    }
                    .padding()
                }
                else if viewModel.tags.isEmpty {
                    EmptyListView(message: "No Tags")
                }
                else {
                    List(selection: $selection) {
                        ForEach(viewModel.tags) { tag in
                            activeRow(for: tag)
                                .id(tag.id)
                                .tag(tag.id)
                        }
                    }
                }
            }
            .navigationTitle("Select Tag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    toolbarItemTopBarLeading
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    toolbarItemTopBarTrailing
                }
            }
            .environment(\.editMode, $editMode)
            .onAppear {
                setupOnAppear()
            }
        }
    }

    private func activeRow(for tag: Tag) -> some View {
        Button {
            viewModel.toggleSelection(&selection, for: tag.id)
        } label: {
            TagRow(
                tag: tag,
                titleLineLimit: viewModel.titleLineLimit,
                titleFontSize: viewModel.titleFontSize,
                titleLineSpacing: viewModel.titleLineSpacing,
                showColorString: false
            )
        }
        .foregroundStyle(.primary)
        .contentShape(Rectangle())
        .listRowInsets(.init())
        .moveDisabled(false)
        .listRowBackground(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
    }

    /// 初回表示時だけ既存タグから選択を初期化し、再表示時の編集中の選択を保つ。
    private func setupOnAppear() {
        if !didInitializeSelection {
            selection = viewModel.selectedIDs(from: selectedTags)
            didInitializeSelection = true
        }
        isPresentedModally = isPresented
    }

    @ViewBuilder
    private var toolbarItemTopBarLeading: some View {
        if isPresentedModally {
            Button("Close", systemImage: "xmark") {
                dismiss()
            }
        }
    }

    @ViewBuilder
    private var toolbarItemTopBarTrailing: some View {
        Button("Save", systemImage: "checkmark") {
            selectedTags = viewModel.selectedTags(from: selection)
            dismiss()
        }
        .disabled(
            !didInitializeSelection
                || !viewModel.canSave(
                    selection: selection,
                    selectedTags: selectedTags
                )
        )
        .keyboardShortcut("s", modifiers: [.command])
    }
}

private struct SelectTagFetchFailurePreview: View {
    @State
    private var selectedTags: [Tag]
    let viewModel: SelectTagViewModel

    init(selectedTag: Tag, viewModel: SelectTagViewModel) {
        _selectedTags = State(initialValue: [selectedTag])
        self.viewModel = viewModel
    }

    var body: some View {
        VStack {
            SelectTagView(selectedTags: $selectedTags, viewModel: viewModel)
            Text("Selected: \(selectedTags.map(\.title).joined(separator: ", "))")
        }
    }
}

@MainActor
private func makeSelectTagFetchFailurePreview() -> AnyView {
    do {
        let container = try ModelContainer(
            for: Memo.self,
            Tag.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let repository = TagRepository(modelContext: container.mainContext)
        let tag = Tag(title: "Sample Tag", color: "#FF0000")
        try repository.add(tag)
        try repository.add(Tag(title: "Another Tag", color: "#00FF00"))

        var shouldFail = true
        let viewModel = SelectTagViewModel(
            tagRepository: repository,
            userDefaultsRepository: UserDefaultsRepository(),
            fetchTagsHandler: {
                if shouldFail {
                    shouldFail = false
                    throw NSError(
                        domain: "Preview",
                        code: 1,
                        userInfo: [
                            NSLocalizedDescriptionKey: "Simulated tag fetch failure"
                        ]
                    )
                }
                return try repository.tags()
            }
        )

        return AnyView(
            SelectTagFetchFailurePreview(selectedTag: tag, viewModel: viewModel)
                .modelContainer(container)
        )
    }
    catch {
        return AnyView(
            Text("Preview setup failed: \(error.localizedDescription)")
        )
    }
}

#Preview("Tag fetch failure") {
    makeSelectTagFetchFailurePreview()
}
