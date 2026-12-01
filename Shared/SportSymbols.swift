import GearCore

// App und Widget-Extension (Live Activity): dasselbe SF-Symbol je Kategorie.
extension SportCategory {
    var symbolName: String {
        switch self {
        case .cycling: "bicycle"
        case .running: "figure.run"
        case .walkingHiking: "figure.hiking"
        case .swimming: "figure.pool.swim"
        case .fitness: "dumbbell"
        case .winterSports: "figure.skiing.downhill"
        case .ballSports: "soccerball"
        case .racketSports: "tennis.racket"
        case .waterPaddle: "oar.2.crossed"
        case .triathlonMultisport: "figure.mixed.cardio"
        case .climbing: "figure.climbing"
        case .other: "square.grid.2x2"
        }
    }
}
