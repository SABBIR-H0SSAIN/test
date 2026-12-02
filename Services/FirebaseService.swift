import Foundation
import FirebaseCore
import FirebaseFirestore

enum AppError: LocalizedError {
    case firebaseNotConfigured, notSignedIn, profileMissing

    var errorDescription: String? {
        switch self {
        case .firebaseNotConfigured: "Firebase is not configured. Add GoogleService-Info.plist to the app target."
        case .notSignedIn: "Please log in to continue."
        case .profileMissing: "Could not load your profile."
        }
    }
}

enum FirebaseService {
    static var isConfigured: Bool { FirebaseApp.app() != nil }

    static func configure() {
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            print("⚠️ GoogleService-Info.plist not found. Firebase features are disabled.")
            return
        }
        FirebaseApp.configure()
    }

    private static func requireDB() throws -> Firestore {
        guard isConfigured else { throw AppError.firebaseNotConfigured }
        return Firestore.firestore()
    }

    private static func userDoc(_ uid: String) throws -> DocumentReference {
        try requireDB().collection("users").document(uid)
    }

    // MARK: - User Profile

    static func createProfile(uid: String, fullName: String, email: String) async throws {
        try await userDoc(uid).setData([
            "fullName": fullName,
            "email": email,
            "personalBestWPM": 0,
            "createdAt": Timestamp(date: Date())
        ], merge: true)
    }

    static func fetchProfile(uid: String) async throws -> AppUser {
        guard let data = try await userDoc(uid).getDocument().data() else {
            throw AppError.profileMissing
        }
        return AppUser(
            id: uid,
            fullName: data["fullName"] as? String ?? "Typist",
            email: data["email"] as? String ?? "",
            personalBestWPM: (data["personalBestWPM"] as? NSNumber)?.doubleValue ?? 0
        )
    }

    // MARK: - Test Results & History

    static func saveTestResult(_ result: TestResult, userID: String, fullName: String) async throws {
        let userRef = try userDoc(userID)

        // 1. Save test result to user's history subcollection
        try await userRef.collection("testHistory").document(result.id).setData([
            "duration": result.duration,
            "wpm": result.wpm,
            "rawWPM": result.rawWPM,
            "accuracy": result.accuracy,
            "totalCharacters": result.totalCharacters,
            "correctCharacters": result.correctCharacters,
            "errors": result.errors,
            "createdAt": Timestamp(date: result.createdAt)
        ])

        // 2. Update personal best if beaten
        let currentBest = (try await userRef.getDocument().data()?["personalBestWPM"] as? NSNumber)?.doubleValue ?? 0
        if result.wpm > currentBest {
            try await userRef.setData(["personalBestWPM": result.wpm], merge: true)
        }

        // 3. Update global leaderboard if this beats the user's previous best
        let leaderboardRef = try requireDB().collection("leaderboard").document(userID)
        let data = try await leaderboardRef.getDocument().data()
        let bestWPM = (data?["bestWPM"] as? NSNumber)?.doubleValue ?? 0
        let bestAccuracy = (data?["bestAccuracy"] as? NSNumber)?.doubleValue ?? 0

        let isBetter = result.totalCharacters > 0 && result.wpm > 0 && (
            result.wpm > bestWPM || (result.wpm == bestWPM && result.accuracy > bestAccuracy)
        )
        if isBetter {
            try await leaderboardRef.setData([
                "fullName": fullName,
                "bestWPM": result.wpm,
                "bestAccuracy": result.accuracy,
                "updatedAt": Timestamp(date: Date())
            ], merge: true)
        }
    }

    static func observeHistory(
        uid: String,
        onUpdate: @escaping @MainActor (Result<[TestResult], Error>) -> Void
    ) -> () -> Void {
        let listener = Firestore.firestore().collection("users").document(uid)
            .collection("testHistory")
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .addSnapshotListener { snapshot, error in
                let update: Result<[TestResult], Error> = if let error {
                    .failure(error)
                } else {
                    .success(snapshot?.documents.compactMap(parseTestResult) ?? [])
                }
                Task { @MainActor in onUpdate(update) }
            }
        return { listener.remove() }
    }

    private static func parseTestResult(_ doc: QueryDocumentSnapshot) -> TestResult? {
        let data = doc.data()
        guard let duration = (data["duration"] as? NSNumber)?.intValue else { return nil }
        return TestResult(
            id: doc.documentID,
            duration: duration,
            wpm: (data["wpm"] as? NSNumber)?.doubleValue ?? 0,
            rawWPM: (data["rawWPM"] as? NSNumber)?.doubleValue ?? 0,
            accuracy: (data["accuracy"] as? NSNumber)?.doubleValue ?? 0,
            totalCharacters: (data["totalCharacters"] as? NSNumber)?.intValue ?? 0,
            correctCharacters: (data["correctCharacters"] as? NSNumber)?.intValue ?? 0,
            errors: (data["errors"] as? NSNumber)?.intValue ?? 0,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }

    // MARK: - Leaderboard

    static func fetchLeaderboard() async throws -> [LeaderboardEntry] {
        let snapshot = try await requireDB().collection("leaderboard")
            .order(by: "bestWPM", descending: true)
            .limit(to: 10)
            .getDocuments()

        return snapshot.documents.map { doc in
            let data = doc.data()
            return LeaderboardEntry(
                id: doc.documentID,
                fullName: data["fullName"] as? String ?? "Typist",
                bestWPM: (data["bestWPM"] as? NSNumber)?.doubleValue ?? 0,
                bestAccuracy: (data["bestAccuracy"] as? NSNumber)?.doubleValue ?? 0,
                updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue() ?? .distantPast
            )
        }
        .sorted { $0.bestWPM == $1.bestWPM ? $0.bestAccuracy > $1.bestAccuracy : $0.bestWPM > $1.bestWPM }
    }

    // MARK: - Custom Passages

    static func fetchCustomPassages(uid: String) async throws -> [CustomPassage] {
        let snapshot = try await userDoc(uid).collection("customPassages")
            .order(by: "createdAt", descending: true)
            .getDocuments()

        return snapshot.documents.compactMap { doc in
            let data = doc.data()
            guard let title = data["title"] as? String,
                  let content = data["content"] as? String else { return nil }
            return CustomPassage(
                id: doc.documentID,
                title: title,
                content: content,
                createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
            )
        }
    }

    static func addCustomPassage(uid: String, title: String, content: String) async throws {
        try await userDoc(uid).collection("customPassages").document().setData([
            "title": title,
            "content": content,
            "createdAt": Timestamp(date: Date())
        ])
    }

    static func updateCustomPassage(uid: String, passageID: String, title: String, content: String) async throws {
        try await userDoc(uid).collection("customPassages").document(passageID).updateData([
            "title": title,
            "content": content
        ])
    }

    static func deleteCustomPassage(uid: String, passageID: String) async throws {
        try await userDoc(uid).collection("customPassages").document(passageID).delete()
    }
}
