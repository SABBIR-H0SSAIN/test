import SwiftUI

struct PracticeView: View {
    @Environment(AuthViewModel.self) private var auth
    @AppStorage("testDuration") private var selectedDuration = 60

    @State private var randomPassage: Passage?
    @State private var isLoadingRandom = false
    @State private var customPassages: [CustomPassage] = []
    @State private var isLoadingCustom = true
    @State private var customError: String?
    @State private var editorMode: EditorMode?
    @State private var passageToDelete: CustomPassage?

    private enum EditorMode: Identifiable {
        case new
        case edit(CustomPassage)

        var id: String { if case .edit(let p) = self { p.id } else { "new" } }
        var passage: CustomPassage? { if case .edit(let p) = self { p } else { nil } }
    }

    var body: some View {
        AppBackground {
            ScrollView {
                VStack(spacing: 16) {
                    randomPassageCard
                    customTextCard
                    customPassageList
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            }
            .refreshable { await loadCustomPassages() }
        }
        .navigationTitle("Practice")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editorMode) { mode in
            PassageEditorSheet(passage: mode.passage) { title, content in
                try await savePassage(title: title, content: content, mode: mode)
            }
        }
        .alert("Delete passage?", isPresented: Binding(
            get: { passageToDelete != nil },
            set: { if !$0 { passageToDelete = nil } }
        )) {
            Button("Cancel", role: .cancel) { passageToDelete = nil }
            Button("Delete", role: .destructive) {
                if let passage = passageToDelete { Task { await delete(passage) } }
            }
        } message: {
            Text("This custom passage will be removed permanently.")
        }
        .task { await loadCustomPassages() }
    }

    private var randomPassageCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button { Task { await loadRandomPassage() } } label: {
                ActionCardHeader(icon: "shuffle", title: "Random Passage", subtitle: "A fresh quote or word sprint", isLoading: isLoadingRandom)
            }
            .buttonStyle(.plain)
            .disabled(isLoadingRandom)
            .accessibilityLabel("Load random passage")

            if let randomPassage {
                VStack(alignment: .leading, spacing: 8) {
                    PassagePreview(passage: randomPassage)
                    StartTestButton(passage: randomPassage, duration: selectedDuration).padding(.top, 4)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(AppColor.background))
            }
        }
        .card()
    }

    private var customTextCard: some View {
        Button { editorMode = .new } label: {
            ActionCardHeader(icon: "doc.text", title: "Custom Text", subtitle: "Practice with your own text")
        }
        .buttonStyle(.plain)
        .card()
    }

    private var customPassageList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Your Custom Texts").font(.system(size: 17, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                Spacer()
                Button { editorMode = .new } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(AppColor.primary)
                        .frame(width: 30, height: 30).background(Circle().fill(AppColor.softBlue))
                }
                .accessibilityLabel("Add custom text")
            }

            AsyncContentView(
                isLoading: isLoadingCustom,
                loadingMessage: "Loading your texts...",
                errorMessage: customError,
                isEmpty: customPassages.isEmpty,
                emptyIcon: "doc.badge.plus",
                emptyTitle: "No custom texts",
                emptyMessage: "Add your own passage to practice with it anytime."
            ) {
                Text("Tap a passage to practice. Long press to edit or delete.")
                    .font(.system(size: 12)).foregroundStyle(AppColor.textSecondary).padding(.top, -4)

                VStack(spacing: 10) {
                    ForEach(customPassages) { customPassageRow($0) }
                }
            }
        }
        .padding(.top, 4)
    }

    private func customPassageRow(_ passage: CustomPassage) -> some View {
        NavigationLink {
            TypingTestView(
                passage: Passage(id: passage.id, title: passage.title, content: passage.content, source: "Custom"),
                duration: selectedDuration
            )
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "doc.text")
                    .font(.system(size: 16, weight: .medium)).foregroundStyle(AppColor.primary)
                    .frame(width: 38, height: 38).background(RoundedRectangle(cornerRadius: 11).fill(AppColor.softBlue))

                VStack(alignment: .leading, spacing: 3) {
                    Text(passage.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                    Text("Created \(passage.createdAt.formatted(.dateTime.month(.abbreviated).day()))")
                        .font(.system(size: 12)).foregroundStyle(AppColor.textSecondary)
                }

                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(AppColor.textSecondary)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppColor.card))
        .contextMenu {
            Button("Edit") { editorMode = .edit(passage) }
            Button("Delete", role: .destructive) { passageToDelete = passage }
        }
    }

    private func loadRandomPassage() async {
        guard !isLoadingRandom else { return }
        isLoadingRandom = true
        randomPassage = await PassageService.fetchRandomPassage(wordCount: PassageService.wordCount(for: selectedDuration))
        isLoadingRandom = false
    }

    private func loadCustomPassages() async {
        guard let userID = auth.user?.id else { isLoadingCustom = false; return }
        isLoadingCustom = customPassages.isEmpty
        customError = nil
        do {
            customPassages = try await FirebaseService.fetchCustomPassages(uid: userID)
        } catch {
            customError = error.localizedDescription
        }
        isLoadingCustom = false
    }

    private func savePassage(title: String, content: String, mode: EditorMode) async throws {
        guard let userID = auth.user?.id else { throw AppError.notSignedIn }
        switch mode {
        case .new: try await FirebaseService.addCustomPassage(uid: userID, title: title, content: content)
        case .edit(let passage): try await FirebaseService.updateCustomPassage(uid: userID, passageID: passage.id, title: title, content: content)
        }
        await loadCustomPassages()
    }

    private func delete(_ passage: CustomPassage) async {
        guard let userID = auth.user?.id else { return }
        passageToDelete = nil
        do {
            try await FirebaseService.deleteCustomPassage(uid: userID, passageID: passage.id)
            customPassages.removeAll { $0.id == passage.id }
        } catch {
            customError = error.localizedDescription
        }
    }
}

private struct ActionCardHeader: View {
    let icon: String
    let title: String
    let subtitle: String
    var isLoading = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold)).foregroundStyle(AppColor.primary)
                .frame(width: 40, height: 40).background(RoundedRectangle(cornerRadius: 12).fill(AppColor.softBlue))

            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 16, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                Text(subtitle).font(.system(size: 13)).foregroundStyle(AppColor.textSecondary)
            }

            Spacer()

            if isLoading { ProgressView().tint(AppColor.primary) }
            else { Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(AppColor.textSecondary) }
        }
    }
}

private struct PassageEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let passage: CustomPassage?
    let onSave: (String, String) async throws -> Void

    @State private var title: String
    @State private var content: String
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(passage: CustomPassage?, onSave: @escaping (String, String) async throws -> Void) {
        self.passage = passage
        self.onSave = onSave
        _title = State(initialValue: passage?.title ?? "")
        _content = State(initialValue: passage?.content ?? "")
    }

    var body: some View {
        NavigationStack {
            AppBackground {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        TextField("Title", text: $title)
                            .font(.system(size: 16)).padding(.horizontal, 16).frame(height: 52).inputSurface()

                        TextEditor(text: $content)
                            .font(.system(size: 15)).scrollContentBackground(.hidden).padding(12).frame(minHeight: 180).inputSurface()

                        if let errorMessage { ErrorText(message: errorMessage) }

                        Button { Task { await save() } } label: {
                            if isSaving { ProgressView().tint(.white) }
                            else { Text(passage == nil ? "Save Passage" : "Update Passage") }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(isSaving)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(passage == nil ? "New Passage" : "Edit Passage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }.foregroundStyle(AppColor.textSecondary)
                }
            }
        }
    }

    private func save() async {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { errorMessage = "Please add a title."; return }
        guard TypingCalculator.typingText(cleanContent).count >= 20 else {
            errorMessage = "The passage needs at least 20 characters you can type on a keyboard."
            return
        }

        isSaving = true
        errorMessage = nil
        do {
            try await onSave(cleanTitle, cleanContent)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSaving = false
    }
}

#Preview {
    NavigationStack { PracticeView().environment(AuthViewModel()) }
}
