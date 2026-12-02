import SwiftUI

// MARK: - Colors & Styling

enum AppColor {
    static let primary = Color(hex: 0x0878E8)
    static let sky = Color(hex: 0x38BDF8)
    static let background = Color(hex: 0xF5F9FF)
    static let card = Color.white
    static let textPrimary = Color(hex: 0x10233F)
    static let textSecondary = Color(hex: 0x718096)
    static let correct = Color(hex: 0x16A34A)
    static let incorrect = Color(hex: 0xEF4444)
    static let softBlue = Color(hex: 0xEAF4FF)
    static let border = Color(hex: 0xE3EAF3)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

struct AppBackground<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            AppColor.background.ignoresSafeArea()

            GeometryReader { geo in
                Circle().fill(AppColor.sky.opacity(0.12)).frame(width: geo.size.width * 0.95)
                    .blur(radius: 60).offset(x: geo.size.width * 0.35, y: -geo.size.height * 0.32)
                Circle().fill(AppColor.primary.opacity(0.06)).frame(width: geo.size.width * 0.8)
                    .blur(radius: 60).offset(x: -geo.size.width * 0.4, y: geo.size.height * 0.38)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            content()
        }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
            .frame(maxWidth: .infinity).frame(height: 52)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(AppColor.primary))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold)).foregroundStyle(AppColor.primary)
            .frame(maxWidth: .infinity).frame(height: 52)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(AppColor.card))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AppColor.primary, lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(AppColor.card))
            .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 4)
    }

    func inputSurface(borderColor: Color = AppColor.border, lineWidth: CGFloat = 1) -> some View {
        self.background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppColor.card))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(borderColor, lineWidth: lineWidth))
    }
}

// MARK: - Brand & Inputs

struct TypeSprintLogo: View {
    var size: CGFloat = 30

    var body: some View {
        HStack(spacing: 0) {
            Text("Type").foregroundStyle(AppColor.textPrimary)
            Text("Sprint").foregroundStyle(AppColor.primary)
        }
        .font(.system(size: size, weight: .heavy, design: .rounded))
        .italic()
    }
}

struct PageIndicator: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { index in
                Circle().fill(index == current ? AppColor.primary : AppColor.primary.opacity(0.2)).frame(width: 8, height: 8)
            }
        }
        .accessibilityLabel("Page \(current + 1) of \(count)")
    }
}

struct AppTextField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isSecure = false
    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil
    var capitalization: TextInputAutocapitalization = .never
    var submitLabel: SubmitLabel = .return
    var focus: FocusState<Bool>.Binding? = nil
    var onSubmit: (() -> Void)? = nil

    @State private var isRevealed = false
    private var isFocused: Bool { focus?.wrappedValue ?? false }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(isFocused ? AppColor.primary : AppColor.textSecondary)
                .frame(width: 22)

            Group {
                if isSecure && !isRevealed { SecureField(placeholder, text: $text) }
                else { TextField(placeholder, text: $text) }
            }
            .font(.system(size: 16)).foregroundStyle(AppColor.textPrimary)
            .textInputAutocapitalization(capitalization).autocorrectionDisabled()
            .keyboardType(keyboardType).textContentType(textContentType).submitLabel(submitLabel)
            .modifier(OptionalFocusModifier(focus: focus))
            .onSubmit { onSubmit?() }

            if isSecure {
                Button {
                    isRevealed.toggle()
                    // Swapping SecureField and TextField can drop focus, so restore it.
                    if let focus, focus.wrappedValue {
                        DispatchQueue.main.async { focus.wrappedValue = true }
                    }
                } label: {
                    Image(systemName: isRevealed ? "eye.slash" : "eye")
                        .font(.system(size: 16, weight: .medium)).foregroundStyle(AppColor.textSecondary)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isRevealed ? "Hide password" : "Show password")
            }
        }
        .padding(.leading, 16).padding(.trailing, isSecure ? 4 : 16)
        .frame(height: 54)
        .inputSurface(borderColor: isFocused ? AppColor.primary : AppColor.border, lineWidth: isFocused ? 1.5 : 1)
        .animation(.easeInOut(duration: 0.15), value: isFocused)
    }
}

private struct OptionalFocusModifier: ViewModifier {
    let focus: FocusState<Bool>.Binding?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let focus { content.focused(focus) } else { content }
    }
}

// MARK: - Shared Cards & State Views

struct PersonalBestCard: View {
    let wpm: Double

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 24)).foregroundStyle(Color(hex: 0xF2B705))
                .frame(width: 46, height: 46).background(Circle().fill(Color.white.opacity(0.9)))

            VStack(alignment: .leading, spacing: 2) {
                Text("Personal Best").font(.system(size: 13, weight: .medium)).foregroundStyle(AppColor.textSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(Int(wpm.rounded()))").font(.system(size: 28, weight: .bold)).foregroundStyle(AppColor.textPrimary)
                    Text("WPM").font(.system(size: 13, weight: .semibold)).foregroundStyle(AppColor.textSecondary)
                }
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0xEDF6FF), Color(hex: 0xDDEEFF)], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
    }
}

struct LoadingStateView: View {
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            ProgressView().tint(AppColor.primary)
            Text(message).font(.system(size: 14)).foregroundStyle(AppColor.textSecondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 48)
    }
}

struct AsyncContentView<Content: View>: View {
    let isLoading: Bool
    let loadingMessage: String
    let errorMessage: String?
    var onRetry: (() -> Void)? = nil
    let isEmpty: Bool
    let emptyIcon: String
    let emptyTitle: String
    let emptyMessage: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        if isLoading {
            LoadingStateView(message: loadingMessage)
        } else if let errorMessage {
            if let onRetry {
                VStack(spacing: 10) {
                    ErrorText(message: errorMessage)
                    Button("Try again", action: onRetry)
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(AppColor.primary)
                }
                .padding(.vertical, 24)
            } else {
                ErrorText(message: errorMessage)
            }
        } else if isEmpty {
            VStack(spacing: 10) {
                Image(systemName: emptyIcon).font(.system(size: 34)).foregroundStyle(AppColor.primary.opacity(0.5))
                Text(emptyTitle).font(.system(size: 16, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                Text(emptyMessage).font(.system(size: 14)).foregroundStyle(AppColor.textSecondary).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 40).padding(.horizontal, 20)
            .card()
        } else {
            content()
        }
    }
}

struct PassagePreview: View {
    let passage: Passage

    var body: some View {
        Text(passage.title)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(AppColor.textPrimary)
        Text(passage.content)
            .font(.system(size: 13))
            .foregroundStyle(AppColor.textSecondary)
            .lineSpacing(3).lineLimit(3)
        Label(passage.sourceDescription, systemImage: "info.circle")
            .font(.system(size: 12))
            .foregroundStyle(AppColor.textSecondary)
    }
}

struct StartTestButton: View {
    let passage: Passage?
    let duration: Int

    var body: some View {
        NavigationLink {
            if let passage { TypingTestView(passage: passage, duration: duration) }
        } label: {
            HStack(spacing: 8) {
                Text("Start Test")
                Image(systemName: "arrow.right")
            }
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(passage == nil)
        .opacity(passage == nil ? 0.6 : 1)
    }
}

struct ErrorText: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "exclamationmark.circle.fill")
            Text(message)
        }
        .font(.system(size: 13, weight: .medium)).foregroundStyle(AppColor.incorrect)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FormMessage: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill").font(.system(size: 14, weight: .semibold)).padding(.top, 1)
            Text(message).font(.system(size: 13, weight: .medium)).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(AppColor.incorrect)
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppColor.incorrect.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AppColor.incorrect.opacity(0.18), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

struct KeyboardDoneToolbar: ToolbarContent {
    let onDone: () -> Void

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button("Done", action: onDone).fontWeight(.semibold)
        }
    }
}
