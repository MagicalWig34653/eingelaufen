import GearCore
import SwiftUI

/// Gemeinsame Bausteine. Farben nie als einziges Statussignal (SPEC 1.4): Status steht immer als Text daneben.
struct SymbolBadge: View {
    let systemName: String
    var body: some View {
        Image(systemName: systemName)
            .font(.title3)
            // Schmuck im festen Feld: bei den Bedienungshilfen-Größen liefe das Symbol sonst darüber hinaus.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundStyle(.tint)
            .frame(width: 40, height: 40)
            .background(.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            .accessibilityHidden(true)
    }
}

extension View {
    /// „Fertig“ über der Tastatur, damit Zahlenfelder ohne Eingabetaste schließbar sind.
    func keyboardDoneButton(_ focus: FocusState<Bool>.Binding) -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Fertig") { focus.wrappedValue = false }.accessibilityIdentifier("keyboardDone")
            }
        }
    }
}

/// Rounded panel of the track design.
struct Card<Content: View>: View {
    var padding: CGFloat = 15
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(.horizontal, padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: Theme.cardRadius))
    }
}

struct SectionTitle: View {
    let title: LocalizedStringKey
    init(_ title: LocalizedStringKey) { self.title = title }

    var body: some View {
        Text(title)
            .displayFont(18, relativeTo: .title3, maximum: 32)
            .padding(.top, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Label and value in one row; stacked at the accessibility text sizes. Read as one element by VoiceOver.
struct InfoRow: View {
    let label: LocalizedStringKey
    let value: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        layout {
            Text(label)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            Text(value).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// Full-width row button inside a card or below it: filled (main action) or outlined.
struct PillButtonStyle: ButtonStyle {
    var filled = false
    var destructive = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let tint = destructive ? Theme.errorText : Theme.accent
        configuration.label
            .displayFont(16, relativeTo: .body, maximum: 30)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(filled ? Theme.background : tint)
            .background(filled ? tint : .clear, in: Capsule())
            .overlay(Capsule().strokeBorder(tint, lineWidth: filled ? 0 : 1.5))
            .contentShape(Capsule())
            .opacity(!isEnabled ? 0.4 : configuration.isPressed ? 0.7 : 1)
    }
}

/// Picture of a gear: the relief where one exists, otherwise the sport symbol. Decoration only.
struct GearPicture: View {
    let kind: ReliefKind?
    let category: SportCategory
    var ratio: Double?
    var side: CGFloat

    var body: some View {
        Group {
            if kind == .chain {
                // A chain is drawn as an endless strip; fade it out instead of cutting links at the frame.
                ReliefThumbnail(kind: .chain, ratio: ratio, side: side).mask {
                    LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.2),
                                           .init(color: .black, location: 0.8), .init(color: .clear, location: 1)],
                                   startPoint: .leading, endPoint: .trailing)
                }
            } else if let kind {
                ReliefThumbnail(kind: kind, ratio: ratio, side: side)
            } else {
                Image(systemName: DisplayNames.symbol(for: category))
                    .font(.system(size: side * 0.4))
                    .foregroundStyle(Theme.accent)
                    .frame(width: side, height: side)
            }
        }
        .accessibilityHidden(true)
    }
}

extension ReliefKind {
    static func of(_ gear: GearEntity, isComponent: Bool) -> ReliefKind? {
        matching(name: gear.name, category: SportCategory(rawValue: gear.categoryRaw) ?? .other,
                 subtype: gear.subtypeRaw.flatMap(SportSubtype.init(rawValue:)), isComponent: isComponent)
    }
}

/// Picture and share for a gear without mounting. A tyre without any limit would be a blank black square,
/// so a bike borrows the standing of its worst tyre part and otherwise shows the sport symbol.
/// shortcut: stands in until the bike drawings exist (card CAAF3035).
struct GearArt {
    let kind: ReliefKind?
    let ratio: Double?

    init(_ gear: GearEntity, isComponent: Bool, standing: LimitStanding?, parts: [GearEntity],
         standings: [UUID: LimitStanding]) {
        var kind = ReliefKind.of(gear, isComponent: isComponent)
        var ratio = standing?.ratio
        if !isComponent, kind == .tire, ratio == nil {
            ratio = parts.filter { ReliefKind.of($0, isComponent: true) == .tire }.compactMap { standings[$0.id]?.ratio }.max()
            if ratio == nil { kind = nil }
        }
        self.kind = kind
        self.ratio = ratio
    }
}

extension View {
    /// Page of the track design: warm paper, its own large title, the system title only names the back button.
    func trackPage(title: String) -> some View {
        background(Theme.background.ignoresSafeArea())
            .foregroundStyle(Theme.text)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
            }
    }
}
