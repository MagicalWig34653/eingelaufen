import SwiftData
import SwiftUI

/// Screens that need thousands of rows read them off the main thread and show the finished values (M9.3): a `@Query`
/// over 10,000 activities loads them on the main thread and blocks it. Writes still go only through `PersistenceActor`.
extension View {
    /// Fills `value` with `load`, again after every commit and whenever `key` changes. `load` gets its own context
    /// and returns plain values only.
    func stockValue<Key: Equatable & Sendable, Value: Sendable>(
        _ value: Binding<Value?>, key: Key, load: @escaping @Sendable (ModelContext) throws -> Value) -> some View {
        modifier(StockValue(value: value, key: key, load: load))
    }
}

private struct StockValue<Key: Equatable & Sendable, Value: Sendable>: ViewModifier {
    @Binding var value: Value?
    let key: Key
    let load: @Sendable (ModelContext) throws -> Value
    @Environment(\.modelContext) private var context
    /// Every command that changes data adds an outbox entry, so the newest one marks the state of the stock.
    @Query(Self.newest) private var changes: [OutboxEntity]

    private static var newest: FetchDescriptor<OutboxEntity> {
        var descriptor = FetchDescriptor<OutboxEntity>(sortBy: [SortDescriptor(\.sequence, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }

    private struct Token: Equatable {
        var key: Key
        var change: UUID?
    }

    func body(content: Content) -> some View {
        content.task(id: Token(key: key, change: changes.first?.id)) {
            let container = context.container, load = load
            // Detached: SwiftData runs a context on the caller's thread (card 91BB6798).
            let loaded = try? await Task.detached(priority: .userInitiated) { try load(ModelContext(container)) }.value
            if !Task.isCancelled, let loaded { value = loaded }
        }
    }
}

/// Placeholder in the shape of the list that follows, while the stock is being read.
struct StockPlaceholder: View {
    var body: some View {
        List {
            ForEach(0..<2, id: \.self) { _ in
                Section {
                    ForEach(0..<3, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: "Radfahren am Morgen").font(.body.weight(.semibold))
                            Text(verbatim: "1:00 Std. · 20,0 km").font(.footnote)
                        }
                        .frame(minHeight: 44)
                    }
                }
            }
        }
        .redacted(reason: .placeholder)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Wird geladen")
    }
}
