import Foundation
import Combine
import SwiftData // Import SwiftData

@MainActor
class HomeViewModel: ObservableObject {
    @Published var lessons: [LessonData] = []
    @Published var lessonsDueToday: [LessonData] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let reviewAlgorithm: ReviewAlgorithm
    private let reminderScheduler: ReminderScheduler
    private let persistenceService: PersistenceServiceProtocol
    private let curriculumDataLoader: CurriculumDataLoaderProtocol
    
    private let modelContext: ModelContext // New dependency

    init(
        reviewAlgorithm: ReviewAlgorithm = SpacedRepetitionAlgorithm(),
        reminderScheduler: ReminderScheduler = ReminderSchedulerImpl(),
        persistenceService: PersistenceServiceProtocol? = nil, // Make optional to avoid circular dependency
        curriculumDataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader(),
        modelContext: ModelContext // ModelContext must be injected
    ) {
        self.reviewAlgorithm = reviewAlgorithm
        self.reminderScheduler = reminderScheduler
        self.modelContext = modelContext // Assign first
        // Initialize persistenceService with modelContext if not provided
        self.persistenceService = persistenceService ?? SwiftDataPersistenceService(modelContext: modelContext)
        self.curriculumDataLoader = curriculumDataLoader
        loadLessons()
    }

    func loadLessons() {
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
                
                updateLessonsDueToday()
                self.errorMessage = nil
            } catch {
                self.errorMessage = error.localizedDescription
                print("Error loading lessons: \(error)")
            }
            self.isLoading = false
        }
    }

    private func updateLessonsDueToday() {
        let today = Calendar.current.startOfDay(for: Date())
        
        var dueLessons = lessons.filter { lesson in
            guard let nextReviewDate = lesson.nextReviewDate else { return false }
            // Change condition to nextReviewDate <= today
            return nextReviewDate <= today && !lesson.isCompleted
        }
        
        // Fetch all LessonResults once before sorting
        Task { @MainActor in // Ensure this runs on main actor
            let allLessonResults = await persistenceService.loadAllLessonResults()
            let resultsMap = Dictionary(allLessonResults.map { ($0.id, $0) }, uniquingKeysWith: { $0.lastAttempted >= $1.lastAttempted ? $0 : $1 })
            
            // Sort by correctness score (lowest first)
            dueLessons.sort { (lesson1, lesson2) -> Bool in
                // Use lesson1.physicsLesson.id for LessonResult lookup
                let result1 = resultsMap[LessonIdentity.resultID(for: lesson1.physicsLesson.id)]
                let result2 = resultsMap[LessonIdentity.resultID(for: lesson2.physicsLesson.id)]
                
                // Prioritize lessons without a score (not yet attempted or no questions answered)
                if result1 == nil && result2 != nil { return true }
                if result1 != nil && result2 == nil { return false }
                if result1 == nil && result2 == nil { return false } // Keep original order if both have no score
                
                // Sort by score ascending
                return result1!.score < result2!.score
            }
            
            lessonsDueToday = dueLessons
        }
    }
    
    func completeReview(for lessonId: UUID) {
        // Find the lesson by index instead of using subscript with optional
        guard let index = lessons.firstIndex(where: { $0.id == lessonId }) else {
            print("Lesson with id \(lessonId) not found")
            return
        }
        
        // Modify the lesson at the found index
        lessons[index].progress += 0.2
        if lessons[index].progress >= 1.0 {
            lessons[index].progress = 1.0
            lessons[index].isCompleted = true
            // Cancel any pending review notifications for this lesson
            reminderScheduler.cancelReminder(identifier: "teachclear.review.\(lessons[index].id)")
            lessons[index].nextReviewDate = nil
        } else {
            lessons[index].reviewLevel += 1
            let nextReviewDate = reviewAlgorithm.nextReviewDate(for: lessons[index].reviewLevel)
            lessons[index].nextReviewDate = nextReviewDate
            
            // Schedule a specific reminder for the next review
            reminderScheduler.scheduleReviewReminder(for: lessons[index], at: nextReviewDate)
            
            // Schedule a reminder for the day before the review is due
            if let dayBeforeReviewDate = Calendar.current.date(byAdding: .day, value: -1, to: nextReviewDate) {
                reminderScheduler.scheduleReviewReminder(for: lessons[index], at: dayBeforeReviewDate)
            }
        }
        
        lessons[index].lastStudied = Date()
        
        // Save updated lesson to SwiftData
        do {
            try modelContext.save()
        } catch {
            print("Failed to save updated lesson to SwiftData: \(error.localizedDescription)")
        }
        
        updateLessonsDueToday()
    }

    func resetAllProgress() {
        // Delete all LessonData from SwiftData
        do {
            try modelContext.delete(model: LessonData.self)
            try modelContext.delete(model: LessonResult.self)
            try modelContext.save()
        } catch {
            print("Failed to delete all lessons from SwiftData: \(error.localizedDescription)")
        }
        
        // Reload lessons from curriculum data loader
        loadLessons()
        // Cancel all notifications when resetting progress
        reminderScheduler.cancelAll()
    }
}
