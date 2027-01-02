import GearCore
import SwiftData
import SwiftUI
#if DEBUG
import os
#endif

/// Screens that need thousands of rows read them off the main thread and show the finished values (M9.3): a `@Query`
/// over 10,000 activities loads them on the main thread and blocks it. Writes still go only through `PersistenceActor`.
extension View {
    /// Fills `value` with `load`, again after every commit and whenever `key` changes. `load` gets its own context
    /// and returns plain values only.
    /// `quiet` is for an extra read beside the screen's own one: its failure must not add a second message and retry.
    func stockValue<Key: Equatable & Sendable, Value: Sendable>(
        _ value: Binding<Value?>, key: Key, quiet: Bool = false,
        load: @escaping @Sendable (ModelContext) throws -> Value) -> some View {
        modifier(StockValue(value: value, key: key, quiet: quiet, load: load))
    }
}

private struct StockValue<Key: Equatable & Sendable, Value: Sendable>: ViewModifier {
    @Binding var value: Value?
    let key: Key
    let quiet: Bool
    let load: @Sendable (ModelContext) throws -> Value
    @Environment(\.modelContext) private var context
    /// Every command that changes data adds an outbox entry, so the newest one marks the state of the stock.
    @Query(Self.newest) private var changes: [OutboxEntity]
    @State private var attempt = 0
    @State private var failed = false

    private static var newest: FetchDescriptor<OutboxEntity> {
        var descriptor = FetchDescriptor<OutboxEntity>(sortBy: [SortDescriptor(\.sequence, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }

    private struct Token: Equatable {
        var key: Key
        var change: UUID?
        var attempt: Int
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        if quiet {
            content.task(id: token) { await read() }
        } else {
            reporting(content)
        }
    }

    private var token: Token { Token(key: key, change: changes.first?.id, attempt: attempt) }

    private func reporting(_ content: Content) -> some View {
        content
            .environment(\.stockReadFailed, failed)
            // A first read that failed leaves nothing to show; a later one leaves the previous values, so say so.
            .overlay {
                if failed, value == nil {
                    ContentUnavailableView {
                        Label("Laden fehlgeschlagen", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text("Deine Daten konnten nicht gelesen werden. Es wurde nichts geändert.")
                    } actions: {
                        retryButton.prominentAction()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if failed, value != nil {
                    VStack(spacing: 4) {
                        Text("Die Anzeige ist nicht aktuell.").font(.footnote)
                        retryButton
                    }
                    .frame(maxWidth: .infinity).padding(8).background(.bar)
                }
            }
            .task(id: token) { await read() }
    }

    private var retryButton: some View {
        Button("Erneut versuchen") { attempt += 1 }
            .frame(minHeight: 44)
            .accessibilityIdentifier("stockRetry")
    }

    private func read() async {
        failed = false
        do {
            #if DEBUG
            // UI test switches: keep the placeholder until the test releases it, fail the first read of each screen, or
            // fail its first two reloads (the note has to survive a failed retry and go away after a good one). The
            // "Detail" ones leave overview and history alone, so that the screens behind them stay reachable.
            let detail = Value.self == GearLedger.self || Value.self == [InboxEntry].self
            if detail, AppEnvironment.arguments.contains("-UITestHoldDetailReads") { try await StockHold.wait() }
            if detail, attempt == 0, AppEnvironment.arguments.contains("-UITestFailDetailReads") { throw CocoaError(.fileReadUnknown) }
            if value != nil, attempt < 2, AppEnvironment.arguments.contains("-UITestFailStockReloads") {
                throw CocoaError(.fileReadUnknown)
            }
            if AppEnvironment.arguments.contains("-UITestHoldStockReads") { try await StockHold.wait() }
            if attempt == 0, AppEnvironment.arguments.contains("-UITestFailStockReads") { throw CocoaError(.fileReadUnknown) }
            #endif
            let container = context.container, load = load
            // Detached: SwiftData runs a context on the caller's thread (card 91BB6798).
            let loaded = try await Task.detached(priority: .userInitiated) { try load(ModelContext(container)) }.value
            if !Task.isCancelled { value = loaded }
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }
}

#if DEBUG
/// Holds stock reads until the UI test posts a Darwin notification (test and app are separate processes).
private enum StockHold {
    private static let released = OSAllocatedUnfairLock(initialState: false)
    private static let observer: Void = CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in StockHold.release() },
        "de.linolaske.eingelaufen.uitest.releaseStock" as CFString, nil, .deliverImmediately)

    static func wait() async throws {
        _ = observer
        while !released.withLock({ $0 }) { try await Task.sleep(for: .milliseconds(100)) }
    }

    fileprivate static func release() { released.withLock { $0 = true } }
}
#endif

/// Placeholder in the shape of the list that follows, while the stock is being read.
struct StockPlaceholder: View {
    /// A failed read clears the placeholder for the message; the screen keeps its title.
    @Environment(\.stockReadFailed) private var failed

    var body: some View {
        // The list stays after a failed read, only empty: it carries the large title and the background.
        List {
            ForEach(0..<(failed ? 0 : 2), id: \.self) { _ in
                Section {
                    ForEach(0..<3, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: "Radfahren am Morgen").font(.body.weight(.semibold))
                            Text(verbatim: "1:00 Std. · 20,0 km").font(.footnote)
                        }
                        .frame(minHeight: 44)
                    }
                }
                .panelRows()
            }
        }
        .paperList()
        .redacted(reason: .placeholder)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Wird geladen")
        .accessibilityHidden(failed)
    }
}

extension EnvironmentValues {
    @Entry var stockReadFailed = false
}
