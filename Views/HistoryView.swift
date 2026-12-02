import SwiftUI

struct HistoryView: View {
    @Environment(AuthViewModel.self) private var auth

    @State private var results: [TestResult] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var stopListener: (() -> Void)?
    @State private var listenerID = UUID()
    @State private var loadedUserID: String?

    var body: some View {
        AppBackground {
            ScrollView {
                VStack(spacing: 14) {
                    PersonalBestCard(wpm: auth.user?.personalBestWPM ?? 0)

                    AsyncContentView(
                        isLoading: isLoading,
                        loadingMessage: "Loading your history...",
                        errorMessage: errorMessage,
                        onRetry: startListening,
                        isEmpty: results.isEmpty,
                        emptyIcon: "clock",
                        emptyTitle: "No tests yet",
                        emptyMessage: "Complete a typing test and your results will appear here."
                    ) {
                        VStack(spacing: 10) {
                            ForEach(results) { HistoryRow(result: $0) }
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            }
            .refreshable { startListening() }
        }
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            startListening()
            await auth.refreshProfile()
        }
        .onDisappear { stopListening() }
    }

    private func startListening() {
        stopListening()

        let userID = auth.user?.id
        if loadedUserID != userID { results = [] }
        loadedUserID = userID

        guard let userID else {
            isLoading = false
            errorMessage = AppError.notSignedIn.localizedDescription
            return
        }
        guard FirebaseService.isConfigured else {
            isLoading = false
            errorMessage = AppError.firebaseNotConfigured.localizedDescription
            return
        }

        isLoading = results.isEmpty
        errorMessage = nil

        // Ignore callbacks arriving after this listener is stopped.
        let currentID = listenerID
        stopListener = FirebaseService.observeHistory(uid: userID) { update in
            guard listenerID == currentID else { return }
            switch update {
            case .success(let items):
                results = items
                errorMessage = nil
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func stopListening() {
        listenerID = UUID()
        stopListener?()
        stopListener = nil
    }
}

private struct HistoryRow: View {
    let result: TestResult

    var body: some View {
        HStack(spacing: 12) {
            Text("\(result.duration)s")
                .font(.system(size: 12, weight: .semibold)).foregroundStyle(AppColor.primary)
                .padding(.horizontal, 9).padding(.vertical, 6)
                .background(Capsule().fill(AppColor.softBlue))
            Text("\(result.roundedWPM) WPM").font(.system(size: 15, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
            Text("\(result.roundedAccuracy)%").font(.system(size: 14, weight: .medium)).foregroundStyle(AppColor.textSecondary)
            Spacer()
            Text(result.createdAt, format: .dateTime.month(.abbreviated).day())
                .font(.system(size: 13, weight: .medium)).foregroundStyle(AppColor.textSecondary)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppColor.card))
    }
}

#Preview {
    NavigationStack {
        HistoryView().environment(AuthViewModel())
    }
}
