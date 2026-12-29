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
                _ = try await curriculumDataLoader.loadCurriculum()
                // Fetch all LessonData from SwiftData
                let loadedLessons = try modelContext.fetch(FetchDescriptor<LessonData>())
                
                // Calculate overall completion
                let completedCount = loadedLessons.filter { $0.isCompleted }.count
                if loadedLessons.isEmpty {
                    overallCompletion = 0
                } else {
                    overallCompletion = Float(completedCount) / Float(loadedLessons.count)
                }
                
                // Create lesson summaries and calculate correctness
                var totalCorrectAnswers = 0
                var totalQuestions = 0
                
                self.lessonSummaries = loadedLessons.map { lesson in
                    var correctnessScore: Float? = nil
                    // Convert String ID to UUID outside of predicate
                    do {
                        let lessonUUID = LessonIdentity.resultID(for: lesson.physicsLesson.id)
                        let predicate = #Predicate<LessonResult> { lessonResult in
                            lessonResult.id == lessonUUID
                        }
                        if let result = (try? modelContext.fetch(FetchDescriptor<LessonResult>(predicate: predicate)))?.first {
                            correctnessScore = result.score
                            totalCorrectAnswers += result.correctAnswers
                            totalQuestions += result.totalQuestions
                        }
                    }
                    return LessonSummary(id: lesson.id, name: lesson.name, progress: lesson.progress, correctnessScore: correctnessScore)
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
