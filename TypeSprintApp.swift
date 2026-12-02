import SwiftUI

@main
struct TypeSprintApp: App {
    init() {
        FirebaseService.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @State private var auth = AuthViewModel()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        Group {
            if !hasCompletedOnboarding {
                OnboardingView()
            } else if auth.user == nil {
                NavigationStack { LoginView() }
            } else {
                MainTabView()
            }
        }
        .environment(auth)
        .preferredColorScheme(.light)
        .animation(.easeInOut(duration: 0.2), value: hasCompletedOnboarding)
        .animation(.easeInOut(duration: 0.2), value: auth.user?.id)
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house.fill") }

            NavigationStack { HistoryView() }
                .tabItem { Label("History", systemImage: "clock") }

            NavigationStack { LeaderboardView() }
                .tabItem { Label("Leaderboard", systemImage: "trophy") }

            NavigationStack { PracticeView() }
                .tabItem { Label("Practice", systemImage: "doc.text") }
        }
        .tint(AppColor.primary)
    }
}

#Preview {
    RootView()
}
