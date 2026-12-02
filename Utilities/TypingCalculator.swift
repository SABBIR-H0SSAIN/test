import Foundation

enum TypingCalculator {
    struct TypingScore: Equatable {
        var netCharacters = 0
        var correctCharacters = 0
        var incorrectCharacters = 0
        var extraCharacters = 0

        var typedCharacters: Int { correctCharacters + incorrectCharacters + extraCharacters }
    }

    static func netWPM(correctCharacters: Int, seconds: Double) -> Double {
        wpm(characters: correctCharacters, seconds: seconds)
    }

    static func rawWPM(typedCharacters: Int, seconds: Double) -> Double {
        wpm(characters: typedCharacters, seconds: seconds)
    }

    static func wpm(characters: Int, seconds: Double) -> Double {
        guard characters > 0, seconds > 0 else { return 0 }
        return (Double(characters) / 5) / (max(seconds, 1) / 60)
    }

    static func accuracy(correctCharacters: Int, totalCharacters: Int) -> Double {
        guard totalCharacters > 0 else { return 100 }
        return (Double(correctCharacters) / Double(totalCharacters)) * 100
    }

    static func timeString(seconds: Int) -> String {
        let s = max(0, seconds)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    /// Evaluates typed text word-by-word against the target passage.
    static func score(typed: String, target: String) -> TypingScore {
        let typedChars = Array(typed)
        let targetChars = Array(target)
        var score = TypingScore()
        var wordStart = 0

        while wordStart < targetChars.count {
            var wordEnd = wordStart
            repeat {
                let ch = targetChars[wordEnd]
                wordEnd += 1
                if ch == " " || ch == "\n" { break }
            } while wordEnd < targetChars.count

            let targetWord = Array(targetChars[wordStart..<wordEnd])
            let typedStart = min(wordStart, typedChars.count)
            let typedEnd = wordEnd == targetChars.count ? typedChars.count : min(wordEnd, typedChars.count)
            let typedWord = Array(typedChars[typedStart..<typedEnd])

            let wordCorrect = typedWord == targetWord
            let wordCorrectPrefix = targetWord.starts(with: typedWord)

            for i in 0..<typedWord.count {
                guard i < targetWord.count else {
                    score.extraCharacters += 1
                    continue
                }
                let typedCh = typedWord[i]
                let targetCh = targetWord[i]

                if typedCh != targetCh {
                    score.incorrectCharacters += 1
                } else if (targetCh == " " || targetCh == "\n") && !wordCorrect {
                    // Space ending a mistyped word doesn't count as correct.
                    score.extraCharacters += 1
                } else {
                    score.correctCharacters += 1
                    if wordCorrect || wordCorrectPrefix { score.netCharacters += 1 }
                }
            }
            wordStart = wordEnd
        }

        if targetChars.isEmpty { score.extraCharacters += typedChars.count }
        return score
    }

    /// Normalizes passages to clean ASCII so every character is typeable on a standard keyboard.
    static func typingText(_ text: String) -> String {
        let repaired = if text.contains("â€") || text.contains("Ã") || text.contains("Â"),
                          let data = text.data(using: .windowsCP1252),
                          let fixed = String(data: data, encoding: .utf8) {
            fixed
        } else {
            text
        }

        let replacements: [Character: String] = [
            "\u{2018}": "'", "\u{2019}": "'", "\u{201A}": "'", "\u{201B}": "'",
            "\u{201C}": "\"", "\u{201D}": "\"", "\u{201E}": "\"", "\u{00AB}": "\"", "\u{00BB}": "\"",
            "\u{2010}": "-", "\u{2011}": "-", "\u{2012}": "-", "\u{2013}": "-", "\u{2014}": "-", "\u{2015}": "-", "\u{2212}": "-",
            "\u{2026}": "...",
            "\u{00A0}": " ", "\u{2007}": " ", "\u{2009}": " ", "\u{202F}": " ",
            "\u{200B}": "", "\u{FEFF}": ""
        ]

        let mapped = repaired.reduce(into: "") { $0.append(replacements[$1] ?? String($1)) }
        let latin = mapped.applyingTransform(.toLatin, reverse: false)?
            .applyingTransform(.stripDiacritics, reverse: false) ?? mapped

        let ascii = String(latin.filter {
            $0.isASCII && ($0.isWhitespace || ($0.asciiValue.map { $0 >= 32 && $0 <= 126 } ?? false))
        })

        return ascii.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func shorten(_ text: String, limit: Int = 420) -> String {
        let cleaned = typingText(text)
        guard cleaned.count > limit else { return cleaned }

        let clipped = String(cleaned.prefix(limit))
        if let end = clipped.lastIndex(where: { $0 == "." || $0 == "!" || $0 == "?" }),
           clipped.distance(from: clipped.startIndex, to: end) + 1 >= 80 {
            return String(clipped[...end])
        }
        if let space = clipped.lastIndex(of: " "),
           clipped.distance(from: clipped.startIndex, to: space) >= 80 {
            return String(clipped[..<space]) + "..."
        }
        return clipped.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
