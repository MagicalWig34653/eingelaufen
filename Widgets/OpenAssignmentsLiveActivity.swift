import ActivityKit
import AppIntents
import GearCore
import SwiftUI
import WidgetKit

// M7: Widget-Extension nur für die Live Activity und das Steuerelement, das sie startet (ARCHITEKTUR A-05, PLATTFORM
// F-07…F-09). Sie rendert nur den `ContentState`; Tasten laufen als `LiveActivityIntent` im App-Prozess.
// Inhalt (SPEC 7.3): Sportsymbol, Anzahl, jüngste Aktivität mit Datum, Dauer und Distanz, ≤ 2 Tasten, „Weitere“.
// Keine Route, kein Ort, keine weiteren Gesundheitswerte.

@main
struct EingelaufenWidgets: WidgetBundle {
    var body: some Widget {
        OpenAssignmentsLiveActivity()
        ShowOpenAssignmentsControl()
    }
}

struct OpenAssignmentsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OpenAssignmentsAttributes.self) { context in
            LockScreenView(state: context.state)
                .padding(16)
                .foregroundStyle(Theme.text)
                .activityBackgroundTint(Theme.background)
                .activitySystemActionForegroundColor(Theme.text)
                .widgetURL(EingelaufenLinks.inbox)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: state.sport.symbolName).font(.title2).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    OpenCountText(count: state.openCount).font(.caption).padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text("Womit warst du unterwegs?").displayFont(15, relativeTo: .headline, maximum: 17)
                            .lineLimit(2).multilineTextAlignment(.center)
                        ActivitySummary(state: state).font(.caption).foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) { ButtonRow(state: state) }
            } compactLeading: {
                Image(systemName: state.sport.symbolName)
            } compactTrailing: {
                Text(state.openCount, format: .number).monospacedDigit()
            } minimal: {
                Image(systemName: state.sport.symbolName)
            }
            .widgetURL(EingelaufenLinks.inbox)
        }
    }
}

/// Lock screen in the track design: the question, the distance large, up to two one-tap answers.
/// The system limits the height to 160 points, so text sizes are capped.
private struct LockScreenView: View {
    let state: LiveActivityContent

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Womit warst du unterwegs?")
                    .displayFont(16, relativeTo: .headline, maximum: 20)
                    .lineLimit(2).minimumScaleFactor(0.8)
                Spacer(minLength: 6)
                OpenCountText(count: state.openCount).font(.footnote).foregroundStyle(Theme.muted)
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: state.sport.symbolName).foregroundStyle(Theme.accent).accessibilityHidden(true)
                if let distance = state.distanceText {
                    Text(distance).displayFont(24, relativeTo: .title2, maximum: 28).lineLimit(1)
                }
                // Date and duration on their own lines, smaller rather than cut off: the height is fixed.
                Text(state.timeParts.joined(separator: "\n")).font(.footnote).foregroundStyle(Theme.muted)
                    .lineLimit(2).minimumScaleFactor(0.7)
            }
            .accessibilityElement(children: .combine)
            ButtonRow(state: state)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

private struct OpenCountText: View {
    let count: Int
    var body: some View { Text("\(count) offen") }
}

/// Datum, Dauer und – nur wenn gemessen – Distanz. Fehlende Distanz wird weggelassen, nie als 0 gezeigt.
private struct ActivitySummary: View {
    let state: LiveActivityContent

    var body: some View {
        Text([state.timeText, state.distanceText].compactMap { $0 }.joined(separator: " · ")).lineLimit(1)
    }
}

private extension LiveActivityContent {
    var timeText: String { timeParts.joined(separator: " · ") }

    var timeParts: [String] {
        [startAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()),
         Duration.seconds(durationSeconds).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))]
    }

    var distanceText: String? {
        distanceMeters.map {
            Measurement(value: $0 / 1_000, unit: UnitLength.kilometers)
                .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1))))
        }
    }
}

private struct ButtonRow: View {
    let state: LiveActivityContent

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(state.buttons.enumerated()), id: \.offset) { _, button in
                Button(intent: ResolveAssignmentIntent(LiveActivityTap(pendingID: state.pendingID,
                                                                       proposalRevision: state.proposalRevision,
                                                                       kind: button.kind, gearIDs: button.gearIDs))) {
                    Label(button.title, systemImage: button.kind == .confirm ? "checkmark" : "arrow.right")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7) // zwei Tasten teilen sich die Breite: Radname lieber kleiner als gekürzt
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PillStyle(filled: button.kind == .confirm))
                .accessibilityLabel(button.kind == .confirm ? Text("Übernehmen: \(button.title)") : Text("Wählen: \(button.title)"))
            }
            if state.hasMore {
                Link(destination: EingelaufenLinks.inbox) {
                    Text("Weitere").padding(.horizontal, 4)
                }
                .font(.subheadline)
                .foregroundStyle(Theme.accent)
            }
        }
    }
}

/// The app's pill button, sized for a Live Activity.
private struct PillStyle: ButtonStyle {
    let filled: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(filled ? Theme.panel : Theme.accent)
            .padding(.horizontal, 10)
            .frame(minHeight: 40)
            .background {
                if filled { Capsule().fill(Theme.accent) } else { Capsule().strokeBorder(Theme.accent, lineWidth: 1.5) }
            }
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Steuerelement im Kontrollzentrum: zulässiger Start aus dem Hintergrund per `LiveActivityIntent` (F-07, Spike S-2).
struct ShowOpenAssignmentsControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "de.linolaske.eingelaufen.openAssignments") {
            ControlWidgetButton(action: ShowOpenAssignmentsIntent()) {
                Label("Offene Zuordnungen", systemImage: "bicycle")
            }
        }
        .displayName("Offene Zuordnungen")
        .description("Zeigt offene Zuordnungen als Live Activity.")
    }
}
