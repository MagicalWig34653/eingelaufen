import SwiftUI

/// Shared look of the screens in the track design: paper background, panel cards, wide headings, pill buttons.

extension View {
    /// Native `Form`/`List` on the warm paper. Rows need `.panelRows()` on each section.
    func paperList() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
    }

    func panelRows() -> some View { listRowBackground(Theme.panel) }

    /// A card as on the overview.
    func panelCard(radius: CGFloat = Theme.cardRadius) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: radius))
    }
}

/// Screen headline; the navigation title stays for the back button and VoiceOver.
struct ScreenHeadline: View {
    let text: LocalizedStringKey
    var body: some View {
        Text(text)
            // Capped and allowed to shrink: the wide face would otherwise break long words apart.
            .displayFont(31, relativeTo: .largeTitle, maximum: 40)
            .minimumScaleFactor(0.7)
            .foregroundStyle(Theme.text)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Section heading in place of the small grey list header.
struct SectionTitle: View {
    let text: LocalizedStringKey
    init(_ text: LocalizedStringKey) { self.text = text }
    var body: some View {
        Text(text)
            .displayFont(18, relativeTo: .title3, maximum: 32)
            .foregroundStyle(Theme.text)
            .textCase(nil)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Large number with a smaller unit, e.g. "8,4 km".
struct BigValue: View {
    let text: String
    var size: CGFloat = 38
    var body: some View {
        Text(text)
            .displayFont(size, relativeTo: size > 28 ? .largeTitle : .title2, maximum: max(44, size * 1.45))
            .foregroundStyle(Theme.text)
    }
}

/// Pill button: filled for the one main action, outlined for the rest. At least 52 points high.
struct PillButtonStyle: ButtonStyle {
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .displayFont(16, relativeTo: .body, maximum: 30)
            .multilineTextAlignment(.center)
            .foregroundStyle(filled ? Theme.panel : Theme.accent)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background {
                if filled {
                    Capsule().fill(Theme.accent)
                } else {
                    Capsule().strokeBorder(Theme.accent, lineWidth: 1.5)
                }
            }
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension View {
    /// Hidden principal item: the headline in the content is the visible title.
    func headlineInContent() -> some View {
        navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            }
    }
}

/// At the largest text sizes the value of a menu picker is cut off; a picker that opens its own page wraps it.
private struct WrappingPickerStyle: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        if typeSize.isAccessibilitySize {
            content.pickerStyle(.navigationLink)
        } else {
            content
        }
    }
}

extension View {
    func wrappingPicker() -> some View { modifier(WrappingPickerStyle()) }
}
