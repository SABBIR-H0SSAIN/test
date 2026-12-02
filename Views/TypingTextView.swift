import SwiftUI
import UIKit

/// Wraps UITextView so each character can be colored green/red live as the user types.
struct TypingTextView: UIViewRepresentable {
    let passageText: String
    let typedText: String
    let isEditable: Bool
    let onChange: (String) -> Void
    let onFirstKeystroke: () -> Void
    let onKeystroke: (Int, Int) -> Void

    static let bodyFont = UIFont.systemFont(ofSize: 21, weight: .semibold)

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.delegate = context.coordinator
        tv.backgroundColor = .clear
        tv.isScrollEnabled = true
        tv.textContainerInset = UIEdgeInsets(top: 4, left: 0, bottom: 20, right: 0)
        tv.textContainer.lineFragmentPadding = 0
        tv.autocorrectionType = .no
        tv.autocapitalizationType = .none
        tv.spellCheckingType = .no
        tv.smartQuotesType = .no
        tv.smartDashesType = .no
        tv.keyboardType = .asciiCapable
        tv.tintColor = UIColor(AppColor.primary)
        tv.font = Self.bodyFont

        context.coordinator.currentText = typedText
        context.coordinator.applyAttributes(to: tv)
        tv.selectedRange = NSRange(location: 0, length: 0)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak tv] in
            if let tv, tv.isEditable { tv.becomeFirstResponder() }
        }
        return tv
    }

    func updateUIView(_ tv: UITextView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.currentText = typedText
        context.coordinator.applyAttributes(to: tv)

        let becameEditable = isEditable && !context.coordinator.wasEditable
        context.coordinator.wasEditable = isEditable
        tv.isEditable = isEditable

        if isEditable {
            let caret = NSRange(location: context.coordinator.caretOffset(), length: 0)
            if tv.selectedRange != caret { tv.selectedRange = caret }

            // Restore keyboard focus when Retry makes the text view editable again.
            if becameEditable {
                DispatchQueue.main.async { [weak tv] in
                    if let tv, tv.isEditable, !tv.isFirstResponder { tv.becomeFirstResponder() }
                }
            }
        } else if tv.isFirstResponder {
            tv.resignFirstResponder()
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: TypingTextView
        // Updated synchronously on each keystroke so fast typing doesn't drop characters before SwiftUI re-renders.
        var currentText = ""
        var wasEditable = true

        init(_ parent: TypingTextView) { self.parent = parent }

        func applyAttributes(to tv: UITextView) {
            let style = NSMutableParagraphStyle()
            style.lineSpacing = 7
            let attributed = NSMutableAttributedString(
                string: parent.passageText,
                attributes: [.font: TypingTextView.bodyFont, .paragraphStyle: style, .foregroundColor: UIColor(AppColor.textPrimary)]
            )

            var location = 0
            for (index, targetChar) in parent.passageText.enumerated() {
                let len = targetChar.utf16.count
                guard index < currentText.count else { break }
                let typedChar = currentText[currentText.index(currentText.startIndex, offsetBy: index)]
                let color = UIColor(typedChar == targetChar ? AppColor.correct : AppColor.incorrect)
                attributed.addAttribute(.foregroundColor, value: color, range: NSRange(location: location, length: len))
                location += len
            }
            tv.attributedText = attributed
        }

        func caretOffset() -> Int {
            let count = min(currentText.count, parent.passageText.count)
            return parent.passageText.prefix(count).utf16.count
        }

        func textView(_ tv: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
            let insertionPoint = caretOffset()

            if text.isEmpty {
                guard range.length > 0, range.location + range.length == insertionPoint else {
                    tv.selectedRange = NSRange(location: insertionPoint, length: 0)
                    return false
                }
                currentText.removeLast(min(range.length, currentText.count))
                parent.onChange(currentText)
                tv.selectedRange = NSRange(location: caretOffset(), length: 0)
                return false
            }

            guard range.location == insertionPoint, range.length == 0, text != "\n" else {
                tv.selectedRange = NSRange(location: insertionPoint, length: 0)
                return false
            }

            let targets = Array(parent.passageText)
            var updated = currentText
            var correct = 0
            var incorrect = 0

            for char in text where updated.count < targets.count {
                if char == targets[updated.count] { correct += 1 } else { incorrect += 1 }
                updated.append(char)
            }
            guard updated != currentText else { return false }

            if currentText.isEmpty { parent.onFirstKeystroke() }
            // Record keystrokes before onChange because the final character can trigger onFinish.
            if correct + incorrect > 0 { parent.onKeystroke(correct, incorrect) }

            currentText = updated
            parent.onChange(updated)
            tv.selectedRange = NSRange(location: caretOffset(), length: 0)
            return false
        }

        func textViewDidChangeSelection(_ tv: UITextView) {
            guard tv.isEditable else { return }
            let caret = NSRange(location: caretOffset(), length: 0)
            if tv.selectedRange != caret { tv.selectedRange = caret }
        }
    }
}
