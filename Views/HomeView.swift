import SwiftUI

struct HomeView: View {
    @Environment(AuthViewModel.self) private var auth
    @AppStorage("testDuration") private var selectedDuration = 60

    @State private var passage: Passage?
    @State private var isLoadingPassage = false

    private let durations = [30, 60, 120]

    var body: some View {
        AppBackground {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    PersonalBestCard(wpm: auth.user?.personalBestWPM ?? 0)
                    passageCard
                    durationSection
                    StartTestButton(passage: passage, duration: selectedDuration)
                }
                .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await auth.refreshProfile()
            if passage == nil { await loadPassage() }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Hi, \(auth.user?.firstName ?? "there") 👋")
                    .font(.system(size: 24, weight: .bold)).foregroundStyle(AppColor.textPrimary)
                Text("Ready for a typing challenge?")
                    .font(.system(size: 14)).foregroundStyle(AppColor.textSecondary)
            }
            Spacer()
            Menu {
                Button("Log Out", role: .destructive) { auth.logOut() }
            } label: {
                Image(systemName: "person")
                    .font(.system(size: 18, weight: .medium)).foregroundStyle(AppColor.primary)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(AppColor.card))
                    .overlay(Circle().stroke(AppColor.border, lineWidth: 1))
            }
            .accessibilityLabel("Profile menu")
        }
    }

    private var passageCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Practice Passage").font(.system(size: 17, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                Spacer()
                Button { Task { await loadPassage() } } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 15, weight: .semibold)).foregroundStyle(AppColor.primary)
                        .frame(width: 32, height: 32).background(Circle().fill(AppColor.softBlue))
                }
                .disabled(isLoadingPassage)
                .accessibilityLabel("Load another passage")
            }

            if isLoadingPassage && passage == nil {
                LoadingStateView(message: "Loading a fresh passage...")
            } else if let passage {
                VStack(alignment: .leading, spacing: 8) {
                    PassagePreview(passage: passage)
                }
                .padding(.top, 14)

                if isLoadingPassage {
                    ProgressView().tint(AppColor.primary).padding(.top, 8)
                }
            }
        }
        .card()
    }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Select Duration").font(.system(size: 17, weight: .semibold)).foregroundStyle(AppColor.textPrimary)

            HStack(spacing: 10) {
                ForEach(durations, id: \.self) { duration in
                    let isSelected = selectedDuration == duration
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) { selectedDuration = duration }
                    } label: {
                        Text("\(duration)s")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(isSelected ? .white : AppColor.textPrimary)
                            .frame(maxWidth: .infinity).frame(height: 44)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(isSelected ? AppColor.primary : AppColor.card))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(isSelected ? AppColor.primary : AppColor.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func loadPassage() async {
        guard !isLoadingPassage else { return }
        isLoadingPassage = true
        passage = await PassageService.fetchRandomPassage(wordCount: PassageService.wordCount(for: selectedDuration))
        isLoadingPassage = false
    }
}

#Preview {
    NavigationStack {
        HomeView().environment(AuthViewModel())
    }
}
