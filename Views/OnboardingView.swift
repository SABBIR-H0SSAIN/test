import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var page = 0
    private let pageCount = 3

    var body: some View {
        AppBackground {
            VStack(spacing: 0) {
                topBar

                TabView(selection: $page) {
                    OnboardingPage(showLogo: true, title: "Test your typing speed.", message: "Test your typing speed, improve accuracy and track your progress.") {
                        TypingIllustration()
                    }.tag(0)

                    OnboardingPage(showLogo: false, title: "Track Your Progress", message: "See your history, personal best and compete on the leaderboard.") {
                        TargetIllustration()
                    }.tag(1)

                    OnboardingPage(showLogo: false, title: "Practice with\nFresh Content", message: "Get random passages from the web or add your own text.") {
                        DocumentIllustration()
                    }.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                PageIndicator(count: pageCount, current: page)
                    .padding(.vertical, 24)

                Button {
                    withAnimation {
                        if page < pageCount - 1 { page += 1 } else { hasCompletedOnboarding = true }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text(page == pageCount - 1 ? "Get Started" : "Next")
                        if page < pageCount - 1 { Image(systemName: "arrow.right") }
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
    }

    private var topBar: some View {
        HStack {
            if page > 0 {
                Button { withAnimation { page -= 1 } } label: {
                    Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold))
                }
            } else {
                Color.clear.frame(width: 18, height: 18)
            }
            Spacer()
            Button("Skip") { withAnimation { hasCompletedOnboarding = true } }
                .font(.system(size: 17, weight: .semibold))
        }
        .foregroundStyle(AppColor.primary)
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .frame(height: 44)
    }
}

private struct OnboardingPage<Illustration: View>: View {
    let showLogo: Bool
    let title: String
    let message: String
    @ViewBuilder let illustration: () -> Illustration

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)
            illustration().frame(height: 240)
            Spacer(minLength: 16)

            if showLogo {
                TypeSprintLogo(size: 34).padding(.bottom, 18)
            }
            Text(title)
                .font(.system(size: 27, weight: .bold))
                .foregroundStyle(AppColor.textPrimary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
            Text(message)
                .font(.system(size: 15))
                .foregroundStyle(AppColor.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.top, 12)
                .padding(.horizontal, 24)
            Spacer(minLength: 12)
        }
        .padding(.horizontal, 16)
    }
}

private struct TypingIllustration: View {
    var body: some View {
        ZStack {
            Circle().fill(AppColor.softBlue).frame(width: 220, height: 220)
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppColor.card).frame(width: 156, height: 100)
                        .shadow(color: .black.opacity(0.08), radius: 12, x: 0, y: 6)
                    Text("WPM")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(AppColor.primary)
                }
                RoundedRectangle(cornerRadius: 3).fill(AppColor.primary.opacity(0.28)).frame(width: 196, height: 7)
                Image(systemName: "keyboard").font(.system(size: 32)).foregroundStyle(AppColor.primary.opacity(0.55)).padding(.top, 2)
            }
            Image(systemName: "doc.text.fill").font(.system(size: 30)).foregroundStyle(AppColor.sky).offset(x: -98, y: -52)
            Image(systemName: "doc.text.fill").font(.system(size: 22)).foregroundStyle(AppColor.sky.opacity(0.7)).offset(x: 96, y: 24)
        }
    }
}

private struct TargetIllustration: View {
    var body: some View {
        ZStack {
            Circle().fill(AppColor.card).frame(width: 210, height: 210)
                .shadow(color: .black.opacity(0.05), radius: 16, x: 0, y: 6)
            Circle().stroke(AppColor.primary.opacity(0.18), lineWidth: 16).frame(width: 160, height: 160)
            Circle().stroke(AppColor.primary.opacity(0.45), lineWidth: 16).frame(width: 108, height: 108)
            Circle().fill(AppColor.primary).frame(width: 44, height: 44)
            Image(systemName: "arrow.up.right").font(.system(size: 62, weight: .bold))
                .foregroundStyle(AppColor.primary).offset(x: 46, y: -46)
        }
    }
}

private struct DocumentIllustration: View {
    private let lineWidths: [CGFloat] = [74, 102, 86, 96]

    var body: some View {
        ZStack {
            Circle().fill(AppColor.softBlue).frame(width: 220, height: 220)
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppColor.sky.opacity(0.35)).frame(width: 132, height: 156)
                .rotationEffect(.degrees(-4)).offset(x: -8, y: -4)

            VStack(alignment: .leading, spacing: 10) {
                ForEach(lineWidths.indices, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppColor.primary.opacity(i == 0 ? 1 : 0.55))
                        .frame(width: lineWidths[i], height: 9)
                }
            }
            .padding(24)
            .frame(width: 138, height: 166)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppColor.card).shadow(color: .black.opacity(0.09), radius: 12, x: 0, y: 6)
            )

            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 30, weight: .semibold)).foregroundStyle(AppColor.primary)
                .padding(14).background(Circle().fill(AppColor.card))
                .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                .offset(x: 78, y: 62)
        }
    }
}

#Preview {
    OnboardingView()
}
