import SwiftUI

struct LeaderboardView: View {
    @State private var entries: [LeaderboardEntry] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var selectedScope = 0

    private let scopes = ["Global", "This Week"]

    private var visibleEntries: [LeaderboardEntry] {
        guard selectedScope == 1 else { return entries }
        let oneWeekAgo = Date().addingTimeInterval(-7 * 24 * 60 * 60)
        return entries.filter { $0.updatedAt >= oneWeekAgo }
    }

    var body: some View {
        AppBackground {
            VStack(spacing: 0) {
                scopePicker
                    .padding(.horizontal, 20).padding(.bottom, 14)

                ScrollView {
                    VStack(spacing: 10) {
                        AsyncContentView(
                            isLoading: isLoading,
                            loadingMessage: "Loading leaderboard...",
                            errorMessage: errorMessage,
                            onRetry: { Task { await loadLeaderboard() } },
                            isEmpty: visibleEntries.isEmpty,
                            emptyIcon: "trophy",
                            emptyTitle: "No results yet",
                            emptyMessage: "Be the first to save a typing test and top the leaderboard."
                        ) {
                            ForEach(Array(visibleEntries.enumerated()), id: \.element.id) { index, entry in
                                LeaderboardRow(rank: index + 1, entry: entry)
                            }
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 24)
                }
                .refreshable { await loadLeaderboard() }
            }
        }
        .navigationTitle("Leaderboard")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadLeaderboard() }
    }

    private var scopePicker: some View {
        HStack(spacing: 4) {
            ForEach(scopes.indices, id: \.self) { index in
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { selectedScope = index }
                } label: {
                    Text(scopes[index])
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(selectedScope == index ? .white : AppColor.textPrimary)
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(selectedScope == index ? AppColor.primary : .clear))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .inputSurface()
    }

    private func loadLeaderboard() async {
        isLoading = entries.isEmpty
        errorMessage = nil
        do {
            entries = try await FirebaseService.fetchLeaderboard()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

private struct LeaderboardRow: View {
    let rank: Int
    let entry: LeaderboardEntry

    private let avatarColors: [Color] = [
        Color(hex: 0x2E86DE), Color(hex: 0xE74C3C), Color(hex: 0x8E44AD), Color(hex: 0xE67E22), Color(hex: 0x16A085)
    ]
    private var medal: String? { [1: "🥇", 2: "🥈", 3: "🥉"][rank] }
    private var tint: Color { avatarColors[(rank - 1) % avatarColors.count] }

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let medal { Text(medal).font(.system(size: 20)) }
                else { Text("\(rank)").font(.system(size: 14, weight: .semibold)).foregroundStyle(AppColor.textSecondary) }
            }
            .frame(width: 26)

            Circle()
                .fill(tint.opacity(0.15)).frame(width: 36, height: 36)
                .overlay(Text(String(entry.fullName.prefix(1)).uppercased()).font(.system(size: 15, weight: .bold)).foregroundStyle(tint))

            Text(entry.fullName).font(.system(size: 15, weight: .semibold)).foregroundStyle(AppColor.textPrimary).lineLimit(1)
            Spacer(minLength: 8)
            Text("\(Int(entry.bestWPM.rounded())) WPM").font(.system(size: 14, weight: .bold)).foregroundStyle(AppColor.textPrimary)
            Text("\(Int(entry.bestAccuracy.rounded()))%").font(.system(size: 13, weight: .medium)).foregroundStyle(AppColor.textSecondary).frame(width: 40, alignment: .trailing)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(rank <= 3 ? AppColor.softBlue : AppColor.card))
    }
}

#Preview {
    NavigationStack { LeaderboardView() }
}
