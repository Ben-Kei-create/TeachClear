
import Foundation
import Combine
import SwiftData // Import SwiftData

@MainActor
class AnswerHistoryViewModel: ObservableObject {
    @Published var lessonResults: [LessonResult] = []
    @Published var recentAttempts: [PracticeAttempt] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let curriculumDataLoader: CurriculumDataLoaderProtocol // New dependency
    private let modelContext: ModelContext // New dependency
    private var allLessons: [LessonData] = []
    private var curriculumNames: [UUID: String] = [:]
    private var topics: [String: PhysicsLesson] = [:]

    init(curriculumDataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader(),
         modelContext: ModelContext // ModelContext must be injected
    ) {
        self.curriculumDataLoader = curriculumDataLoader // Assign
        self.modelContext = modelContext // Assign
    }

    func loadAnswerHistory() {
        guard !isLoading else { return }
        isLoading = true
        Task {
            do {
                // Load all LessonData from SwiftData
                let loadedLessons = try modelContext.fetch(FetchDescriptor<LessonData>()) 
                self.allLessons = loadedLessons
                let domains = try await curriculumDataLoader.loadCurriculum()
                let loadedTopics = domains.flatMap(\.units).flatMap(\.lessons)
                topics = Dictionary(uniqueKeysWithValues: loadedTopics.map { ($0.id, $0) })
                curriculumNames = Dictionary(uniqueKeysWithValues: loadedTopics.map {
                    (LessonIdentity.resultID(for: $0.id), $0.title)
                })

                // Fetch all LessonResult from SwiftData
                let results = try modelContext.fetch(FetchDescriptor<LessonResult>()) 
                
                // Sort by last attempted date, newest first
                var recent = FetchDescriptor<PracticeAttempt>(sortBy: [SortDescriptor(\.answeredAt, order: .reverse)])
                recent.fetchLimit = 100
                recentAttempts = try modelContext.fetch(recent)
                let latest = Dictionary(results.map { ($0.id, $0) }, uniquingKeysWith: {
                    $0.lastAttempted >= $1.lastAttempted ? $0 : $1
                })
                lessonResults = latest.values.sorted(by: { $0.lastAttempted > $1.lastAttempted })
                errorMessage = nil
            }
            catch {
                errorMessage = error.localizedDescription
                print("Error loading answer history: \(error)")
            }
            isLoading = false
        }
    }
    
    func reviewRoute(for attempt: PracticeAttempt) -> HistoryReviewRoute? {
        guard topics[attempt.topicID] != nil else { return nil }
        let questions = (OfflinePhysicsTutorService.questionBank[attempt.topicID] ?? []).map(\.question)
        return HistoryReviewRoute.make(topicID: attempt.topicID, sourceQuestion: attempt.question,
                                       wasCorrect: attempt.isCorrect, questions: questions)
    }

    func lessonData(for route: HistoryReviewRoute) -> LessonData? {
        guard let topic = topics[route.topicID] else { return nil }
        return allLessons.filter { $0.physicsLesson.id == topic.id }
            .max(by: { ($0.lastStudied ?? .distantPast) < ($1.lastStudied ?? .distantPast) }) ??
            LessonData(id: LessonIdentity.resultID(for: topic.id), name: topic.title, progress: 0,
                       isCompleted: false, physicsLesson: topic, lastStudied: nil, reviewLevel: 0, nextReviewDate: nil)
    }

    func lessonName(for attempt: PracticeAttempt) -> String {
        curriculumNames[LessonIdentity.resultID(for: attempt.topicID)] ?? attempt.topicID
    }

    func nextReviewDate(for result: LessonResult) -> Date? {
        allLessons.first { LessonIdentity.resultID(for: $0.physicsLesson.id) == result.id }?.nextReviewDate
    }

    func lessonName(for result: LessonResult) -> String {
        // Find the corresponding PhysicsLesson title using result.id (which is physicsLesson.id)
        return allLessons.first(where: { LessonIdentity.resultID(for: $0.physicsLesson.id) == result.id })?.physicsLesson.title ?? curriculumNames[result.id] ?? "不明なレッスン"
    }
}
