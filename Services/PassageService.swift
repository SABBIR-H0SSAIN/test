import Foundation

enum PassageService {
    private static let quoteURL = URL(string: "https://api.quotable.kurokeita.dev/api/quotes/random?minLength=180&maxLength=450")!

    static func wordCount(for duration: Int) -> Int {
        max(40, duration)
    }

    /// Tries fetching an online quote first; falls back to a local word-sprint passage if offline.
    static func fetchRandomPassage(wordCount: Int = 60) async -> Passage {
        await fetchQuote() ?? wordPracticePassage(wordCount: wordCount)
    }

    private static func fetchQuote() async -> Passage? {
        var request = URLRequest(url: quoteURL)
        request.timeoutInterval = 8
        request.setValue("TypeSprint/1.0 (typing practice)", forHTTPHeaderField: "User-Agent")

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let decoded = try? JSONDecoder().decode(QuoteResponse.self, from: data) else {
            return nil
        }

        let content = TypingCalculator.shorten(decoded.quote.content, limit: 420)
        guard content.count >= 100 else { return nil }

        let author = TypingCalculator.typingText(decoded.quote.author.name)
        return Passage(
            id: decoded.quote.id ?? UUID().uuidString,
            title: author.isEmpty ? "Quote" : author,
            content: content,
            source: "Quote"
        )
    }

    static func wordPracticePassage(wordCount: Int = 60) -> Passage {
        let count = max(20, wordCount)
        var words: [String] = []
        words.reserveCapacity(count)

        for _ in 0..<count {
            let recent = words.suffix(12)
            let word = (0..<20).lazy
                .compactMap { _ in commonWords.randomElement() }
                .first { !recent.contains($0) } ?? commonWords.randomElement() ?? "the"
            words.append(word)
        }

        return Passage(
            id: UUID().uuidString,
            title: "Word Practice",
            content: words.joined(separator: " "),
            source: "Word list"
        )
    }

    private struct QuoteResponse: Decodable {
        let quote: Quote
        struct Quote: Decodable {
            let id: String?
            let content: String
            let author: Author
            struct Author: Decodable { let name: String }
        }
    }

    private static let commonWords: [String] = Array(Set(
        "the be of and a to in have it that for they with as not on she at by this we you do but from or which one would all will there say who make when can more if no man out other so what time up go about than into could state only new year some take come these know see use get like then first any work now may such give over think most even find day also after way many must look before great back through long where much should well people down just because good each those feel seem how high too place little world very still nation hand old life tell write become here show house both between need mean call develop under last right move thing general school never same another begin while number part turn real leave might want point form off child few small since against ask late home interest large person end open public follow during present without again hold govern around possible head consider word program problem however lead system set order eye plan run keep face fact group play stand increase early course change help line allow add office spend door health art sure war history party within grow result morning reason low win research girl food moment air teacher force offer enough across although remember foot second boy maybe toward able age policy everything love process music buy wait serve send expect build stay fall cut reach remain suggest raise pass sell require report decide pull question answer learn study travel reason simple strong light dark water fire earth road city country family friend night morning today tomorrow week month hour minute always often sometimes usually together alone happy young long short fast slow easy hard clean quiet ready open close start finish listen speak read write count walk jump smile laugh dream hope plan choose follow create share enjoy accept believe carry continue explain imagine improve include matter notice produce protect receive return remember repeat teach understand visit watch wonder"
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
    )).sorted()
}
