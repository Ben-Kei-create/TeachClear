import Foundation
import Combine
import SwiftData

@MainActor
class NotesViewModel: ObservableObject {
    @Published var reflection: String
    @Published var selectedIDs: Set<UUID> = []
    @Published private(set) var attempts: [PracticeAttempt] = []
    @Published private(set) var errorMessage: String?

    private let notesService = NotesService()
    private let draftStore: NoteDraftStore
    let lesson: PhysicsLesson

    init(lesson: PhysicsLesson, draftStore: NoteDraftStore = NoteDraftStore()) {
        self.lesson = lesson
        self.draftStore = draftStore
        reflection = draftStore.load(lessonID: lesson.id)
    }

    var summaryText: String {
        notesService.summary(for: lesson, selectedAttempts: attempts.filter { selectedIDs.contains($0.id) }, reflection: reflection)
    }

    func loadAttempts(from context: ModelContext) {
        let id = lesson.id
        var descriptor = FetchDescriptor<PracticeAttempt>(predicate: #Predicate { $0.topicID == id },
                                                           sortBy: [SortDescriptor(\.answeredAt, order: .reverse)])
        descriptor.fetchLimit = 30
        do {
            attempts = try context.fetch(descriptor)
            selectedIDs.formIntersection(Set(attempts.map(\.id)))
            errorMessage = nil
        } catch {
            attempts = []
            selectedIDs = []
            errorMessage = "回答履歴を読み込めませんでした。"
        }
    }

    func toggleSelection(_ id: UUID) {
        guard attempts.contains(where: { $0.id == id }) else { return }
        if selectedIDs.contains(id) { selectedIDs.remove(id) } else { selectedIDs.insert(id) }
    }

    func saveReflection() { draftStore.save(reflection, lessonID: lesson.id) }
}
