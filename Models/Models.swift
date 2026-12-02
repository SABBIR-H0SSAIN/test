import Foundation

// MARK: - Passage Models

struct Passage: Identifiable, Equatable, Hashable {
    let id: String
    var title: String
    var content: String
    var source: String

    var sourceDescription: String {
        switch source {
        case "Quote": return "Quote from the web"
        case "Word list": return "Monkeytype-style words"
        default: return source
        }
    }

    static let fallback = Passage(
        id: "offline-fallback",
        title: "The Art of Typing",
        content: "Typing quickly is a skill that improves with steady practice. Keep your hands relaxed, look at the screen instead of the keyboard, and focus on accuracy before speed.",
        source: "Offline"
    )
}

struct CustomPassage: Identifiable, Equatable {
    let id: String
    var title: String
    var content: String
    var createdAt: Date
}

// MARK: - Test & User Models

struct TestResult: Identifiable, Equatable {
    var id: String = UUID().uuidString
    var duration: Int
    var wpm: Double
    var rawWPM: Double = 0
    var accuracy: Double
    var totalCharacters: Int
    var correctCharacters: Int
    var errors: Int
    var createdAt: Date = Date()

    var roundedWPM: Int { Int(wpm.rounded()) }
    var roundedRawWPM: Int { Int(rawWPM.rounded()) }
    var roundedAccuracy: Int { Int(accuracy.rounded()) }
}

struct AppUser: Identifiable, Equatable {
    let id: String
    var fullName: String
    var email: String
    var personalBestWPM: Double

    var firstName: String {
        fullName.split(separator: " ").first.map(String.init) ?? fullName
    }
}

struct LeaderboardEntry: Identifiable, Equatable {
    let id: String
    var fullName: String
    var bestWPM: Double
    var bestAccuracy: Double
    var updatedAt: Date
}
