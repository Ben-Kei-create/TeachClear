import Foundation

/// Search only local authored curriculum and guide text, never learner notes or conversations.
struct CurriculumSearchResult: Identifiable {
    let domain: PhysicsDomain
    let unit: PhysicsUnit
    let lesson: PhysicsLesson
    var id: String { lesson.id }
}

enum CurriculumSearch {
    static func search(_ query: String, domains: [PhysicsDomain], guides: [String: LessonGuide] = LessonGuide.catalog) -> [CurriculumSearchResult] {
        let terms = query.split(whereSeparator: \.isWhitespace).map { normalize(String($0)) }.filter { !$0.isEmpty }
        guard !terms.isEmpty else { return [] }
        return domains.flatMap { domain in
            domain.units.flatMap { unit in
                unit.lessons.compactMap { lesson -> CurriculumSearchResult? in
                    let guide = guides[lesson.id]
                    let fields = [lesson.id, lesson.title, lesson.lessonDescription ?? "", domain.title, unit.title,
                                  guide?.objective ?? "", guide?.principle ?? "", guide?.formula ?? "", guide?.conditions ?? ""]
                    let searchable = fields.map(normalize)
                    guard terms.allSatisfy({ term in searchable.contains(where: { $0.contains(term) }) }) else { return nil }
                    return CurriculumSearchResult(domain: domain, unit: unit, lesson: lesson)
                }
            }
        }
    }

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .widthInsensitive, .diacriticInsensitive], locale: Locale(identifier: "ja_JP"))
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "²", with: "^2")
            .filter { !$0.isWhitespace }
    }
}
