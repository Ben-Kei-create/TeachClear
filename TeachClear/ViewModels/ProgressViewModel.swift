import Foundation
import Combine
import SwiftData // Import SwiftData

// This struct is defined in the spec for the ViewModel
struct LessonSummary: Identifiable {
    let id: UUID
    let name: String
    let progress: Float
    var correctnessScore: Float? // New property for correctness
}

@MainActor
class ProgressViewModel: ObservableObject {
    @Published var overallCompletion: Float = 0
    @Published var overallCorrectness: Float = 0 // New property for overall correctness
    @Published var lessonSummaries: [LessonSummary] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let curriculumDataLoader: CurriculumDataLoaderProtocol // New dependency
    private let modelContext: ModelContext // New dependency

    init(curriculumDataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader(),
         modelContext: ModelContext // ModelContext must be injected
    ) {
        self.curriculumDataLoader = curriculumDataLoader // Assign
        self.modelContext = modelContext // Assign
        reload() // Call reload without arguments
    }

    func reload() { // Removed arguments
        isLoading = true
        Task {
            do {
                let domains = try await curriculumDataLoader.loadCurriculum()
                let topics = domains.flatMap(\.units).flatMap(\.lessons)
                let loadedLessons = try modelContext.fetch(FetchDescriptor<LessonData>())
                let results = try modelContext.fetch(FetchDescriptor<LessonResult>())
                let stored = Dictionary(loadedLessons.map { ($0.physicsLesson.id, $0) }, uniquingKeysWith: {
                    ($0.lastStudied ?? .distantPast) >= ($1.lastStudied ?? .distantPast) ? $0 : $1
                })
                let byResultID = Dictionary(results.map { ($0.id, $0) }, uniquingKeysWith: {
                    $0.lastAttempted >= $1.lastAttempted ? $0 : $1
                })
                let completedCount = topics.filter { stored[$0.id]?.isCompleted == true }.count
                overallCompletion = topics.isEmpty ? 0 : Float(completedCount) / Float(topics.count)
                var totalCorrectAnswers = 0
                var totalQuestions = 0
                lessonSummaries = topics.map { topic in
                    let id = LessonIdentity.resultID(for: topic.id)
                    let result = byResultID[id]
                    totalCorrectAnswers += result?.correctAnswers ?? 0
                    totalQuestions += result?.totalQuestions ?? 0
                    return LessonSummary(id: id, name: topic.title, progress: stored[topic.id]?.progress ?? 0,
                                         correctnessScore: (result?.totalQuestions ?? 0) > 0 ? result?.score : nil)
                }
                // Calculate overall correctness
                if totalQuestions > 0 {
                    overallCorrectness = Float(totalCorrectAnswers) / Float(totalQuestions)
                } else {
                    overallCorrectness = 0
                }
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
                print("Error loading lessons for progress: \(error)")
            }
            isLoading = false
        }
    }
}
