import Foundation
import Combine
import SwiftData

struct LessonSummary: Identifiable {
    let id: UUID
    let topic: PhysicsLesson
    let domainID: String
    let progress: Float
    let correctnessScore: Float?
    let reviewDue: Bool
    let completed: Bool
    var name: String { topic.title }
}

struct DomainProgressSummary: Identifiable {
    let id: String
    let name: String
    let iconName: String
    let metrics: ProgressMetrics
}

@MainActor
class ProgressViewModel: ObservableObject {
    @Published private(set) var overall = ProgressMetrics(totalLessons: 0, attemptedLessons: 0,
        completedLessons: 0, totalAnswers: 0, correctAnswers: 0)
    @Published private(set) var domainSummaries: [DomainProgressSummary] = []
    @Published private(set) var lessonSummaries: [LessonSummary] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let curriculumDataLoader: CurriculumDataLoaderProtocol
    private let modelContext: ModelContext
    private var storedLessons: [String: LessonData] = [:]

    init(curriculumDataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader(), modelContext: ModelContext) {
        self.curriculumDataLoader = curriculumDataLoader
        self.modelContext = modelContext
    }

    func reload() {
        guard !isLoading else { return }
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                let domains = try await curriculumDataLoader.loadCurriculum()
                let topics = domains.flatMap(\.units).flatMap(\.lessons)
                let loaded = try modelContext.fetch(FetchDescriptor<LessonData>())
                let results = try modelContext.fetch(FetchDescriptor<LessonResult>())
                let stored = Dictionary(loaded.map { ($0.physicsLesson.id, $0) }, uniquingKeysWith: {
                    ($0.lastStudied ?? .distantPast) >= ($1.lastStudied ?? .distantPast) ? $0 : $1
                })
                storedLessons = stored
                let byResultID = Dictionary(results.map { ($0.id, $0) }, uniquingKeysWith: {
                    $0.lastAttempted >= $1.lastAttempted ? $0 : $1
                })
                let evidence = topics.map { topic in
                    let result = byResultID[LessonIdentity.resultID(for: topic.id)]
                    return ProgressMetrics.Evidence(topicID: topic.id,
                        completed: stored[topic.id]?.isCompleted ?? false,
                        totalAnswers: result?.totalQuestions ?? 0, correctAnswers: result?.correctAnswers ?? 0)
                }
                overall = ProgressMetrics.summarize(topicIDs: topics.map(\.id), evidence: evidence)
                let today = Calendar.current.startOfDay(for: Date())
                domainSummaries = domains.map { domain in
                    DomainProgressSummary(id: domain.id, name: domain.title, iconName: domain.iconName,
                        metrics: ProgressMetrics.summarize(topicIDs: domain.units.flatMap(\.lessons).map(\.id),
                                                           evidence: evidence))
                }
                lessonSummaries = domains.flatMap { domain in
                    domain.units.flatMap(\.lessons).map { topic in
                        let id = LessonIdentity.resultID(for: topic.id)
                        let result = byResultID[id]
                        let lesson = stored[topic.id]
                        let progress = lesson?.progress ?? 0
                        return LessonSummary(id: id, topic: topic, domainID: domain.id,
                            progress: max(0, min(progress, 1)),
                            correctnessScore: (result?.totalQuestions ?? 0) > 0 ? result?.score : nil,
                            reviewDue: lesson?.isCompleted != true && (lesson?.nextReviewDate.map {
                                Calendar.current.startOfDay(for: $0) <= today
                            } ?? false),
                            completed: lesson?.isCompleted ?? false)
                    }
                }
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func lessonData(for summary: LessonSummary) -> LessonData {
        let topic = summary.topic
        let existing = storedLessons[topic.id]
        return existing ?? LessonData(id: summary.id, name: topic.title, progress: 0, isCompleted: false,
            physicsLesson: topic, lastStudied: nil, reviewLevel: 0, nextReviewDate: nil)
    }
}
