import Foundation
import Combine
import SwiftData // Import SwiftData

@MainActor
class HomeViewModel: ObservableObject {
    @Published var lessons: [LessonData] = []
    @Published var lessonsDueToday: [LessonData] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let reminderScheduler: ReminderScheduler
    private let persistenceService: PersistenceServiceProtocol
    private let curriculumDataLoader: CurriculumDataLoaderProtocol
    
    private let modelContext: ModelContext // New dependency

    init(
        reminderScheduler: ReminderScheduler = ReminderSchedulerImpl(),
        persistenceService: PersistenceServiceProtocol? = nil, // Make optional to avoid circular dependency
        curriculumDataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader(),
        modelContext: ModelContext // ModelContext must be injected
    ) {
        self.reminderScheduler = reminderScheduler
        self.modelContext = modelContext // Assign first
        // Initialize persistenceService with modelContext if not provided
        self.persistenceService = persistenceService ?? SwiftDataPersistenceService(modelContext: modelContext)
        self.curriculumDataLoader = curriculumDataLoader
        loadLessons()
    }

    func loadLessons() {
        guard !isLoading else { return }
        self.isLoading = true
        Task {
            do {
                let domains = try await curriculumDataLoader.loadCurriculum()
                // Convert PhysicsLesson from domains to LessonData
                var loadedLessons: [LessonData] = []
                for domain in domains {
                    for unit in domain.units {
                        for physicsLesson in unit.lessons {
                            // Check if LessonData already exists in SwiftData
                            if let existingLessonData = try modelContext.fetch(FetchDescriptor<LessonData>()).first(where: { $0.physicsLesson.id == physicsLesson.id }) {
                                loadedLessons.append(existingLessonData)
                            } else {
                                // Create new LessonData and insert into context
                                let lessonData = LessonData(
                                    id: LessonIdentity.resultID(for: physicsLesson.id),
                                    name: physicsLesson.title,
                                    progress: 0.0,
                                    isCompleted: false,
                                    physicsLesson: physicsLesson,
                                    lastStudied: nil,
                                    reviewLevel: 0,
                                    nextReviewDate: nil
                                )
                                modelContext.insert(lessonData)
                                loadedLessons.append(lessonData)
                            }
                        }
                    }
                }
                // Save all newly created lessons
                try modelContext.save()

                // Filter lessons to include only those the user has taken
                // Fetch all LessonResults from SwiftData
                let allLessonResults = await persistenceService.loadAllLessonResults() // This is async
                let takenLessonPhysicsIds = Set(allLessonResults.map(\.id)) // Convert UUID to String for comparison
                
                self.lessons = loadedLessons.filter { lesson in
                    return takenLessonPhysicsIds.contains(LessonIdentity.resultID(for: lesson.physicsLesson.id))
                }
                
                updateLessonsDueToday(results: allLessonResults)
                self.errorMessage = nil
            } catch {
                self.errorMessage = error.localizedDescription
                print("Error loading lessons: \(error)")
            }
            self.isLoading = false
        }
    }

    private func updateLessonsDueToday(results: [LessonResult]) {
        let today = Calendar.current.startOfDay(for: Date())
        let resultsMap = Dictionary(results.map { ($0.id, $0) },
                                    uniquingKeysWith: { $0.lastAttempted >= $1.lastAttempted ? $0 : $1 })
        lessonsDueToday = lessons.filter { lesson in
            guard let date = lesson.nextReviewDate else { return false }
            return Calendar.current.startOfDay(for: date) <= today && !lesson.isCompleted
        }.sorted { first, second in
            let a = resultsMap[LessonIdentity.resultID(for: first.physicsLesson.id)]?.score ?? -1
            let b = resultsMap[LessonIdentity.resultID(for: second.physicsLesson.id)]?.score ?? -1
            return a == b ? first.physicsLesson.id < second.physicsLesson.id : a < b
        }
    }

    func resetAllProgress() {
        // Delete all LessonData from SwiftData
        do {
            try modelContext.delete(model: LessonData.self)
            try modelContext.delete(model: LessonResult.self)
            try modelContext.delete(model: PracticeAttempt.self)
            try modelContext.save()
        } catch {
            modelContext.rollback()
            errorMessage = "学習履歴を削除できませんでした。"
            return
        }
        
        // Reload lessons from curriculum data loader
        loadLessons()
        // Cancel all notifications when resetting progress
        reminderScheduler.cancelAll()
    }
}
