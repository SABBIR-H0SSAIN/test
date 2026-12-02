import SwiftUI

struct TypingTestView: View {
    let passage: Passage
    let duration: Int

    @State private var viewModel: TypingTestViewModel
    @State private var showResult = false

    init(passage: Passage, duration: Int) {
        var safePassage = passage
        let content = TypingCalculator.typingText(passage.content)
        safePassage.content = content.isEmpty ? Passage.fallback.content : content

        self.passage = safePassage
        self.duration = duration
        _viewModel = State(wrappedValue: TypingTestViewModel(passage: safePassage, duration: duration))
    }

    var body: some View {
        AppBackground {
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    StatCard(value: "\(Int(viewModel.wpm.rounded()))", label: "WPM", tint: AppColor.textPrimary)
                    StatCard(value: "\(Int(viewModel.accuracy.rounded()))%", label: "Accuracy", tint: AppColor.textPrimary)
                    StatCard(value: "\(viewModel.errors)", label: "Errors", tint: AppColor.incorrect)
                }

                if !viewModel.hasStarted {
                    Text("Start typing to begin the timer.")
                        .font(.system(size: 13))
                        .foregroundStyle(AppColor.textSecondary)
                }

                TypingTextView(
                    passageText: passage.content,
                    typedText: viewModel.typedText,
                    isEditable: !viewModel.isFinished,
                    onChange: { viewModel.updateTypedText($0) },
                    onFirstKeystroke: { viewModel.startIfNeeded() },
                    onKeystroke: { viewModel.registerKeystrokes(correct: $0, incorrect: $1) }
                )
                .padding(.horizontal, 2)
                .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 8)
        }
        .navigationTitle("Typing Test")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { timerPill }
        }
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(isPresented: $showResult) {
            if let result = viewModel.result {
                ResultView(result: result) {
                    viewModel.reset()
                    showResult = false
                }
            }
        }
        .onAppear {
            viewModel.onFinish = { _ in
                // Defer navigation because onFinish can fire during a UITextView update.
                DispatchQueue.main.async { showResult = true }
            }
        }
        .onDisappear { viewModel.stopTimer() }
    }

    private var timerPill: some View {
        HStack(spacing: 6) {
            Image(systemName: "timer").font(.system(size: 13, weight: .semibold))
            Text(viewModel.timeText).font(.system(size: 15, weight: .semibold)).monospacedDigit()
        }
        .foregroundStyle(AppColor.primary)
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(Capsule().fill(AppColor.softBlue))
    }
}

private struct StatCard: View {
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 22, weight: .bold)).foregroundStyle(tint).monospacedDigit()
            Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(AppColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppColor.card))
        .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 3)
    }
}

#Preview {
    NavigationStack {
        TypingTestView(passage: .fallback, duration: 60)
    }
}
