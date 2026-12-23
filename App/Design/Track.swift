import GearCore
import SwiftUI

/// The track: a quiet lane with a painted centre line, the dot is where you are. One lap is the user's own limit.
/// Purely decorative for VoiceOver; the text next to it always states the status (never colour alone).
struct TrackLane: View {
    let ratio: Double
    let state: RuleState
    var height: CGFloat = 16
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var progress: Double { min(1, max(0, ratio)) }
    private var dot: CGFloat { height * 1.25 }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let span = max(0, width - height)
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track)
                Capsule().fill(fill).frame(width: height + span * progress)
                Rectangle().fill(Theme.trackLine)
                    .frame(width: max(0, width - height), height: 1.5)
                    .offset(x: height / 2)
                Circle().fill(Theme.accent)
                    .overlay(Circle().strokeBorder(Theme.panel, lineWidth: 2.5).padding(-2.5))
                    .frame(width: dot, height: dot)
                    .offset(x: span * progress - (dot - height) / 2)
            }
            .animation(reduceMotion ? nil : .spring(duration: 0.7), value: progress)
        }
        .frame(height: height)
        .padding(.vertical, 4)
        .accessibilityHidden(true)
    }

    private var fill: AnyShapeStyle {
        switch state {
        case .due: AnyShapeStyle(Theme.red)
        case .dueSoon:
            // Grey up to 74 % of the lane, red beyond: the last stretch before the own limit.
            AnyShapeStyle(LinearGradient(stops: [
                .init(color: Theme.trackFill, location: min(1, 0.74 / max(0.74, progress))),
                .init(color: Theme.red, location: min(1, 0.74 / max(0.74, progress))),
            ], startPoint: .leading, endPoint: .trailing))
        case .belowInterval, .unknown: AnyShapeStyle(Theme.trackFill)
        }
    }
}

/// Up to four lanes around one infield; the most urgent one runs outside. Each lane opens its gear.
struct TrackOval: View {
    struct Lane: Identifiable {
        var id: UUID
        var number: Int
        var ratio: Double
        var state: RuleState
        var accessibilityLabel: String
    }

    let lanes: [Lane]
    let count: Int
    let open: (UUID) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let size = CGSize(width: 328, height: 248)
    private static let radii: [CGFloat] = [112, 91, 70, 49]

    var body: some View {
        GeometryReader { geometry in
            let scale = geometry.size.width / Self.size.width
            ZStack {
                ForEach(Array(lanes.prefix(Self.radii.count).enumerated()), id: \.element.id) { index, lane in
                    let path = Self.path(radius: Self.radii[index]).applying(.init(scaleX: scale, y: scale))
                    Button { open(lane.id) } label: {
                        laneView(path, lane: lane, radius: Self.radii[index], scale: scale)
                    }
                    .buttonStyle(.plain)
                    .contentShape(path.strokedPath(StrokeStyle(lineWidth: 20 * scale, lineCap: .round)))
                    .accessibilityLabel(lane.accessibilityLabel)
                    .accessibilityIdentifier("lane.\(lane.number)")
                }
                VStack(spacing: 2) {
                    Text("\(count)").displayFont(44, relativeTo: .largeTitle, maximum: 52)
                    Text("zu prüfen").font(.footnote).foregroundStyle(Theme.muted)
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                }
                .allowsHitTesting(false)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("trackCount")
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Deine Bahnen")
    }

    private func laneView(_ path: Path, lane: Lane, radius: CGFloat, scale: CGFloat) -> some View {
        let progress = min(1, max(0.001, lane.ratio))
        let style = StrokeStyle(lineWidth: 18 * scale, lineCap: .round)
        let end = path.trimmedPath(from: 0, to: progress).currentPoint ?? .zero
        return ZStack {
            path.stroke(Theme.track, style: style)
            switch lane.state {
            case .due: path.trimmedPath(from: 0, to: progress).stroke(Theme.red, style: style)
            case .dueSoon:
                path.trimmedPath(from: 0, to: progress).stroke(Theme.red, style: style)
                path.trimmedPath(from: 0, to: min(progress, 0.74)).stroke(Theme.trackFill, style: style)
            case .belowInterval, .unknown:
                path.trimmedPath(from: 0, to: progress).stroke(Theme.trackFill, style: style)
            }
            path.stroke(Theme.trackLine, style: StrokeStyle(lineWidth: 1.4 * scale, lineCap: .round))
            Circle().fill(Theme.accent)
                .overlay(Circle().stroke(Theme.background, lineWidth: 3 * scale))
                .frame(width: 23 * scale, height: 23 * scale)
                .position(end)
            Text("\(lane.number)")
                .font(Font(DisplayFont.uiFont(size: 12 * scale)))
                .foregroundStyle(Theme.trackLine)
                .position(x: 205 * scale, y: (Self.size.height / 2 + radius) * scale)
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.7), value: progress)
    }

    /// Starts at the finish line bottom right and runs counterclockwise on screen.
    private static func path(radius r: CGFloat) -> Path {
        let left: CGFloat = 122, right: CGFloat = 206, middle = size.height / 2
        var path = Path()
        path.move(to: CGPoint(x: right, y: middle + r))
        path.addArc(center: CGPoint(x: right, y: middle), radius: r,
                    startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
        path.addLine(to: CGPoint(x: left, y: middle - r))
        path.addArc(center: CGPoint(x: left, y: middle), radius: r,
                    startAngle: .degrees(-90), endAngle: .degrees(-270), clockwise: true)
        path.addLine(to: CGPoint(x: right - 19, y: middle + r))
        return path
    }
}

/// The "E as a track" mark of the app icon, as in the navigation bar.
struct LogoMark: View {
    var body: some View {
        Canvas { context, size in
            // Drawing space 120…880 × 130…894 of the icon.
            let s = min(size.width / 760, size.height / 764)
            context.translateBy(x: -120 * s, y: -130 * s)
            context.scaleBy(x: s, y: s)
            var lane = Path()
            lane.move(to: CGPoint(x: 786, y: 148))
            lane.addLine(to: CGPoint(x: 496, y: 148))
            lane.addArc(center: CGPoint(x: 496, y: 512), radius: 364, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
            lane.addLine(to: CGPoint(x: 786, y: 876))
            lane.addArc(center: CGPoint(x: 786, y: 804), radius: 72, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
            lane.addLine(to: CGPoint(x: 496, y: 732))
            lane.addArc(center: CGPoint(x: 496, y: 512), radius: 220, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: false)
            lane.addLine(to: CGPoint(x: 786, y: 292))
            lane.addArc(center: CGPoint(x: 786, y: 220), radius: 72, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
            lane.closeSubpath()
            context.fill(lane, with: .color(Theme.red))
            context.fill(Path(roundedRect: CGRect(x: 348, y: 440, width: 350, height: 144), cornerRadius: 72), with: .color(Theme.red))
            var line = Path()
            line.move(to: CGPoint(x: 786, y: 217))
            line.addLine(to: CGPoint(x: 496, y: 217))
            line.addArc(center: CGPoint(x: 496, y: 512), radius: 295, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
            line.addLine(to: CGPoint(x: 786, y: 807))
            context.stroke(line, with: .color(Theme.trackLine), lineWidth: 23)
            context.fill(Path(ellipseIn: CGRect(x: 708, y: 434, width: 156, height: 156)), with: .color(Theme.accent))
        }
        .accessibilityHidden(true)
    }
}
