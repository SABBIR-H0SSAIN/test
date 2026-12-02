import SwiftUI

struct ResultView: View {
    @Environment(AuthViewModel.self) private var auth

    let result: TestResult
    let onRetry: () -> Void

    @State private var isSaving = false
    @State private var isSaved = false
    @State private var saveError: String?

    private let confetti: [(color: Color, w: CGFloat, h: CGFloat, deg: Double, x: CGFloat, y: CGFloat)] = [
        (AppColor.primary.opacity(0.5), 18, 5, -32, -58, -8),
        (AppColor.sky.opacity(0.6), 16, 5, 28, 60, -20),
        (Color(hex: 0xF2B705).opacity(0.6), 12, 4, -20, -46, 18),
        (Color(hex: 0xF2B705).opacity(0.7), 10, 4, 35, 52, 16)
    ]

    var body: some View {
        AppBackground {
            ScrollView {
                VStack(spacing: 20) {
                    trophy

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(result.roundedWPM)").font(.system(size: 46, weight: .bold)).foregroundStyle(AppColor.primary)
                        Text("WPM").font(.system(size: 24, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                    }

                    Text("Accuracy: \(result.roundedAccuracy)%")
                        .font(.system(size: 15, weight: .semibold)).foregroundStyle(AppColor.correct)
                        .padding(.horizontal, 18).padding(.vertical, 9)
                        .background(Capsule().fill(Color(hex: 0xE6F7EC)))

                    detailsCard
                    actions

                    if let saveError { ErrorText(message: saveError) }
                }
                .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 24)
            }
        }
        .navigationTitle("Test Result")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private var trophy: some View {
        ZStack {
            ForEach(confetti.indices, id: \.self) { i in
                let c = confetti[i]
                Ellipse().fill(c.color).frame(width: c.w, height: c.h)
                    .rotationEffect(.degrees(c.deg)).offset(x: c.x, y: c.y)
            }
            Image(systemName: "trophy.fill")
                .font(.system(size: 76))
                .foregroundStyle(LinearGradient(colors: [Color(hex: 0xF7C948), Color(hex: 0xE7A914)], startPoint: .top, endPoint: .bottom))
        }
        .frame(height: 96)
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            DetailRow(icon: "timer", title: "Duration", value: "\(result.duration) seconds")
            Divider().background(AppColor.border)
            DetailRow(icon: "speedometer", title: "Raw WPM", value: "\(result.roundedRawWPM)")
            Divider().background(AppColor.border)
            DetailRow(icon: "character.cursor.ibeam", title: "Typed Characters", value: "\(result.totalCharacters)")
            Divider().background(AppColor.border)
            DetailRow(icon: "checkmark", title: "Correct Characters", value: "\(result.correctCharacters)")
            Divider().background(AppColor.border)
            DetailRow(icon: "xmark", title: "Errors", value: "\(result.errors)", valueColor: AppColor.incorrect)
        }
        .padding(.horizontal, 16).padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(AppColor.card))
        .shadow(color: .black.opacity(0.04), radius: 12, x: 0, y: 4)
    }

    private var actions: some View {
        HStack(spacing: 12) {
            Button("Retry", action: onRetry).buttonStyle(SecondaryButtonStyle())

            Button { Task { await saveResult() } } label: {
                if isSaving { ProgressView().tint(.white) }
                else { Text(isSaved ? "Saved ✓" : "Save Result") }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isSaving || isSaved)
            .opacity(isSaved ? 0.7 : 1)
        }
    }

    private func saveResult() async {
        guard !isSaved, !isSaving else { return }
        guard let user = auth.user else {
            saveError = AppError.notSignedIn.localizedDescription
            return
        }

        isSaving = true
        saveError = nil
        do {
            try await FirebaseService.saveTestResult(result, userID: user.id, fullName: user.fullName)
            isSaved = true
            auth.updatePersonalBestIfNeeded(result.wpm)
            await auth.refreshProfile()
        } catch {
            saveError = error.localizedDescription
        }
        isSaving = false
    }
}

private struct DetailRow: View {
    let icon: String
    let title: String
    let value: String
    var valueColor: Color = AppColor.textPrimary

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 14, weight: .medium)).foregroundStyle(AppColor.textSecondary).frame(width: 22)
            Text(title).font(.system(size: 15)).foregroundStyle(AppColor.textPrimary)
            Spacer()
            Text(value).font(.system(size: 15, weight: .semibold)).foregroundStyle(valueColor)
        }
        .padding(.vertical, 14)
    }
}

#Preview {
    NavigationStack {
        ResultView(
            result: TestResult(duration: 60, wpm: 65, rawWPM: 78, accuracy: 96, totalCharacters: 312, correctCharacters: 299, errors: 4),
            onRetry: {}
        )
        .environment(AuthViewModel())
    }
}
