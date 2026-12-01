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
                        Text("Ausrüstung zuordnen").font(.headline)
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

private struct LockScreenView: View {
    let state: LiveActivityContent

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label("Ausrüstung zuordnen", systemImage: state.sport.symbolName).font(.headline)
                Spacer()
                OpenCountText(count: state.openCount).font(.subheadline).foregroundStyle(.secondary)
            }
            ActivitySummary(state: state).font(.subheadline)
            ButtonRow(state: state)
        }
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
        Text(parts.joined(separator: " · ")).lineLimit(1)
    }

    private var parts: [String] {
        var parts = [state.startAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())]
        parts.append(Duration.seconds(state.durationSeconds).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
        if let meters = state.distanceMeters {
            parts.append(Measurement(value: meters / 1_000, unit: UnitLength.kilometers)
                .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1)))))
        }
        return parts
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
                .buttonStyle(.borderedProminent)
                .tint(button.kind == .confirm ? .accentColor : .gray)
                .accessibilityLabel(button.kind == .confirm ? Text("Übernehmen: \(button.title)") : Text("Wählen: \(button.title)"))
            }
            if state.hasMore {
                Link(destination: EingelaufenLinks.inbox) {
                    Text("Weitere").padding(.horizontal, 4)
                }
                .font(.subheadline)
            }
        }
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
