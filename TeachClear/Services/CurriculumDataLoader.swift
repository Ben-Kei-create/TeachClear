
import Foundation

protocol CurriculumDataLoaderProtocol {
    func loadCurriculum() async throws -> [PhysicsDomain]
}

class JSONCurriculumDataLoader: CurriculumDataLoaderProtocol {
    func loadCurriculum() async throws -> [PhysicsDomain] {
        guard let url = Bundle.main.url(forResource: "physics_curriculum", withExtension: "json") else {
            throw CurriculumLoadingError.fileNotFound
        }
        
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        let domains = try decoder.decode([PhysicsDomain].self, from: data)
        try Self.validate(domains)
        return domains
    }
    
    static func validate(_ domains: [PhysicsDomain]) throws {
        let units = domains.flatMap(\.units)
        let lessons = units.flatMap(\.lessons)
        let bank = OfflinePhysicsTutorService.questionBank
        let allExercises = bank.values.flatMap { $0 }
        let numericRulesValid = NumericPracticeRule.catalog.allSatisfy { question, rule in
            let matches = allExercises.filter { $0.question == question }
            guard matches.count == 1, let exercise = matches.first,
                  exercise.answers.indices.contains(exercise.correctIndex),
                  let parsed = rule.parse(exercise.answers[exercise.correctIndex]) else { return false }
            return rule.isCorrect(parsed)
        }
        guard numericRulesValid, !domains.isEmpty, !units.isEmpty, !lessons.isEmpty,
              Set(domains.map(\.id)).count == domains.count,
              Set(units.map(\.id)).count == units.count,
              Set(lessons.map(\.id)).count == lessons.count,
              Set(lessons.map(\.id)) == Set(bank.keys),
              LessonGuide.isValid(LessonGuide.catalog, lessonIDs: Set(lessons.map(\.id))),
              lessons.allSatisfy({ !$0.id.isEmpty && !$0.title.isEmpty && !$0.initialPrompt.isEmpty }),
              bank.values.allSatisfy({ exercises in
                  exercises.count >= 2 && Set(exercises.map(\.question)).count == exercises.count &&
                  exercises.allSatisfy { exercise in
                      !exercise.question.isEmpty && !exercise.explanation.isEmpty &&
                      exercise.answers.count >= 2 && Set(exercise.answers).count == exercise.answers.count &&
                      exercise.answers.indices.contains(exercise.correctIndex) &&
                      Set(exercise.misconceptions.keys) == Set(exercise.answers.indices.filter { $0 != exercise.correctIndex }) &&
                      exercise.misconceptions.allSatisfy { key, value in
                          exercise.answers.indices.contains(key) && key != exercise.correctIndex && !value.isEmpty
                      }
                  }
              }) else { throw CurriculumLoadingError.invalidContent }
    }

    enum CurriculumLoadingError: Error, LocalizedError {
        case invalidContent
        case fileNotFound
        case decodingFailed(Error)
        
        var errorDescription: String? {
            switch self {
            case .invalidContent: return "教材のIDまたは確認問題が不正です。"
            case .fileNotFound: return "Curriculum JSON file not found."
            case .decodingFailed(let error): return "Failed to decode curriculum data: \(error.localizedDescription)"
            }
        }
    }
}
