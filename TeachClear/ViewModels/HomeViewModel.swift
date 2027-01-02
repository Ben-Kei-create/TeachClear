import Foundation
import Combine
import SwiftData // Import SwiftData

@MainActor
class HomeViewModel: ObservableObject {
    @Published var lessons: [LessonData] = []
    @Published var lessonsDueToday: [LessonData] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published private(set) var recommendation: StudyRecommendation?
    @Published private(set) var recommendedLesson: LessonData?
    @Published private(set) var weeklyPractice: WeeklyPracticeSummary?

    private let reminderScheduler: ReminderScheduler
    private let curriculumDataLoader: CurriculumDataLoaderProtocol
    
    private let modelContext: ModelContext // New dependency

    init(
        reminderScheduler: ReminderScheduler = ReminderSchedulerImpl(),
        curriculumDataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader(),
        modelContext: ModelContext // ModelContext must be injected
    ) {
        self.reminderScheduler = reminderScheduler
        self.modelContext = modelContext // Assign first
        self.curriculumDataLoader = curriculumDataLoader
        loadLessons()
    }

    func loadLessons() {
        guard !isLoading else { return }
        self.isLoading = true
        Task {
            do {
                let domains = try await curriculumDataLoader.loadCurriculum()
                // Fetch the existing rows once; keep the newest if an older install has duplicates.
                let stored = try modelContext.fetch(FetchDescriptor<LessonData>())
                let byTopic = Dictionary(stored.map { ($0.physicsLesson.id, $0) }, uniquingKeysWith: {
                    ($0.lastStudied ?? .distantPast) >= ($1.lastStudied ?? .distantPast) ? $0 : $1
                })
                var loadedLessons: [LessonData] = []
                for domain in domains {
                    for unit in domain.units {
                        for physicsLesson in unit.lessons {
                            // Check if LessonData already exists in SwiftData
                            if let existingLessonData = byTopic[physicsLesson.id] {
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
                let allLessonResults = try modelContext.fetch(FetchDescriptor<LessonResult>())
                let takenLessonPhysicsIds = Set(allLessonResults.map(\.id)) // Convert UUID to String for comparison
                
                self.lessons = loadedLessons.filter { lesson in
                    return takenLessonPhysicsIds.contains(LessonIdentity.resultID(for: lesson.physicsLesson.id))
                }
                
                updateLessonsDueToday(results: allLessonResults)
                let dueIDs = Set(lessonsDueToday.map { $0.physicsLesson.id })
                let resultsByID = Dictionary(allLessonResults.map { ($0.id, $0) }, uniquingKeysWith: {
                    $0.lastAttempted >= $1.lastAttempted ? $0 : $1
                })
                let evidence = loadedLessons.map { lesson in
                    let id = lesson.physicsLesson.id
                    let result = resultsByID[LessonIdentity.resultID(for: id)]
                    return StudyRecommendation.Evidence(topicID: id, totalQuestions: result?.totalQuestions ?? 0,
                        correctAnswers: result?.correctAnswers ?? 0, reviewDue: dueIDs.contains(id), completed: lesson.isCompleted)
                }
                let choice = StudyRecommendation.choose(loadedLessons.map { $0.physicsLesson.id },
                    guides: LessonGuide.catalog, evidence: evidence)
                recommendation = choice
                recommendedLesson = loadedLessons.first { $0.physicsLesson.id == choice?.topicID }
                let now = Date()
                let start = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: now)) ?? now
                let descriptor = FetchDescriptor<PracticeAttempt>(predicate: #Predicate {
                    $0.answeredAt >= start && $0.answeredAt <= now
                })
                weeklyPractice = WeeklyPracticeSummary.make(evidence: try modelContext.fetch(descriptor).map {
                    .init(date: $0.answeredAt, topicID: $0.topicID, correct: $0.isCorrect)
                }, now: now)
                self.errorMessage = nil
            } catch {
                modelContext.rollback()
                recommendation = nil
                recommendedLesson = nil
                weeklyPractice = nil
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
        
        PendingPracticeStore.live.clearAll()
        // Reload lessons from curriculum data loader
        loadLessons()
        // Cancel all notifications when resetting progress
        reminderScheduler.cancelAll()
    }
}
