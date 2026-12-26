import SwiftUI

extension View {
    /// The highlighted action of a screen.
    func prominentAction() -> some View {
        buttonStyle(.borderedProminent).foregroundStyle(Color(uiColor: ProminentAction.label))
    }
}

enum ProminentAction {
    /// The tint turns light in dark mode, where the system's white label is unreadable on it.
    static let label = UIColor.systemBackground
}
