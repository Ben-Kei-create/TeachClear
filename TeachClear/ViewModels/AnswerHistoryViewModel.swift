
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

    init(curriculumDataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader(),
         modelContext: ModelContext // ModelContext must be injected
    ) {
        self.curriculumDataLoader = curriculumDataLoader // Assign
        self.modelContext = modelContext // Assign
        loadAnswerHistory()
    }

    func loadAnswerHistory() {
        isLoading = true
        Task {
            do {
                // Load all LessonData from SwiftData
                let loadedLessons = try modelContext.fetch(FetchDescriptor<LessonData>()) 
                self.allLessons = loadedLessons
                let domains = try await curriculumDataLoader.loadCurriculum()
                curriculumNames = Dictionary(uniqueKeysWithValues: domains.flatMap(\.units).flatMap(\.lessons).map {
                    (LessonIdentity.resultID(for: $0.id), $0.title)
                })

                // Fetch all LessonResult from SwiftData
                let results = try modelContext.fetch(FetchDescriptor<LessonResult>()) 
                
                // Sort by last attempted date, newest first
                var recent = FetchDescriptor<PracticeAttempt>(sortBy: [SortDescriptor(\.answeredAt, order: .reverse)])
                recent.fetchLimit = 100
                recentAttempts = try modelContext.fetch(recent)
                lessonResults = results.sorted(by: { $0.lastAttempted > $1.lastAttempted })
                errorMessage = nil
            }
            catch {
                errorMessage = error.localizedDescription
                print("Error loading answer history: \(error)")
            }
            isLoading = false
        }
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
