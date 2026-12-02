import Foundation
import Observation

@Observable @MainActor
final class TypingTestViewModel {
    let passage: Passage
    let duration: Int

    private(set) var typedText = ""
    private(set) var timeRemaining: Int
    private(set) var elapsedSeconds: Double = 0
    private(set) var hasStarted = false
    private(set) var isFinished = false
    private(set) var result: TestResult?

    @ObservationIgnored var onFinish: ((TestResult) -> Void)?
    @ObservationIgnored private var timerTask: Task<Void, Never>?
    @ObservationIgnored private var startDate: Date?
    @ObservationIgnored private var typedScore = TypingCalculator.TypingScore()

    // Keypress counts are never decremented on delete so corrections still lower accuracy.
    @ObservationIgnored private var keypressCorrect = 0
    @ObservationIgnored private var keypressTotal = 0

    init(passage: Passage, duration: Int) {
        self.passage = passage
        self.duration = duration
        self.timeRemaining = duration
    }

    var errors: Int { keypressTotal - keypressCorrect }
    var accuracy: Double { TypingCalculator.accuracy(correctCharacters: keypressCorrect, totalCharacters: keypressTotal) }
    var wpm: Double { TypingCalculator.netWPM(correctCharacters: typedScore.netCharacters, seconds: elapsedSeconds) }
    var timeText: String { TypingCalculator.timeString(seconds: timeRemaining) }

    func startIfNeeded() {
        guard !hasStarted, !isFinished else { return }
        hasStarted = true
        startDate = Date()
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { break }
                self?.tick()
            }
        }
    }

    func updateTypedText(_ newValue: String) {
        guard !isFinished else { return }
        let limited = String(newValue.prefix(passage.content.count))
        guard limited != typedText else { return }

        typedText = limited
        typedScore = TypingCalculator.score(typed: limited, target: passage.content)
        if limited.count == passage.content.count { finish() }
    }

    func registerKeystrokes(correct: Int, incorrect: Int) {
        guard !isFinished else { return }
        keypressCorrect += correct
        keypressTotal += correct + incorrect
    }

    private func tick() {
        guard hasStarted, !isFinished, let startDate else { return }
        elapsedSeconds = Date().timeIntervalSince(startDate)
        let remaining = Double(duration) - elapsedSeconds
        timeRemaining = max(0, Int(remaining.rounded(.up)))
        if remaining <= 0 { finish() }
    }

    func finish() {
        guard !isFinished else { return }
        isFinished = true
        stopTimer()

        let seconds = hasStarted ? max(1, min(elapsedSeconds, Double(duration))) : 1
        elapsedSeconds = seconds
        timeRemaining = max(0, duration - Int(seconds))

        let testResult = TestResult(
            duration: duration,
            wpm: TypingCalculator.netWPM(correctCharacters: typedScore.netCharacters, seconds: seconds),
            rawWPM: TypingCalculator.rawWPM(typedCharacters: typedScore.typedCharacters, seconds: seconds),
            accuracy: accuracy,
            totalCharacters: typedText.count,
            correctCharacters: typedScore.correctCharacters,
            errors: errors
        )
        result = testResult
        onFinish?(testResult)
    }

    func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    func reset() {
        stopTimer()
        typedText = ""
        typedScore = TypingCalculator.TypingScore()
        keypressCorrect = 0
        keypressTotal = 0
        timeRemaining = duration
        elapsedSeconds = 0
        hasStarted = false
        isFinished = false
        result = nil
        startDate = nil
    }
}
