import Foundation
import Combine
import SwiftData

/// Opening the real store is fallible. Never delete or replace it with an empty
/// in-memory store after a failure: that would hide the user's saved progress.
@MainActor
final class StoreBootstrap: ObservableObject {
    enum State {
        case loading
        case ready(ModelContainer)
        case failed
    }

    @Published private(set) var state: State = .loading
    private let factory: () throws -> ModelContainer

    init(factory: (() throws -> ModelContainer)? = nil) {
        self.factory = factory ?? Self.defaultFactory()
    }

    func openIfNeeded() {
        guard case .loading = state else { return }
        open()
    }

    func retry() {
        guard case .failed = state else { return }
        state = .loading
        open()
    }

    private func open() {
        do { state = .ready(try factory()) }
        catch { state = .failed }
    }

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// Debug fault injection uses only the isolated test store; release never honors arguments.
    static func defaultFactory() -> () throws -> ModelContainer {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        let inMemory = arguments.contains("--teachclear-ui-test")
        var failOnce = inMemory && arguments.contains("--teachclear-ui-store-failure")
        return {
            if failOnce {
                failOnce = false
                throw CocoaError(.fileReadCorruptFile)
            }
            return try makeContainer(inMemory: inMemory)
        }
        #else
        return { try makeContainer() }
        #endif
    }
}
