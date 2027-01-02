import Foundation

/// Authored reference content and explicitly chosen graded records. No AI or raw chat.
@MainActor
struct NotesService {
    func summary(for lesson: PhysicsLesson, selectedAttempts: [PracticeAttempt], reflection: String) -> String {
        var sections = ["# \(lesson.title) 授業ノート"]
        if let guide = LessonGuide.catalog[lesson.id] {
            sections.append("## 学習目標\n" + guide.objective)
            sections.append("## 基本の考え方\n" + guide.principle)
            if let formula = guide.formula {
                sections.append("## 関係式\n" + formula)
                if let reading = LessonGuide.formulaReadings[lesson.id] { sections.append("式の意味：" + reading) }
            }
            sections.append("## 成立条件・注意点\n" + guide.conditions)
        } else if let description = lesson.lessonDescription {
            sections.append("## 概要\n" + description)
        }
        let selected = selectedAttempts.filter { $0.topicID == lesson.id }
            .sorted { $0.answeredAt < $1.answeredAt }
        if !selected.isEmpty {
            let evidence = selected.map { attempt in
                [
                    attempt.question,
                    "選んだ答え：\(attempt.selectedAnswer)",
                    "正解：\(attempt.correctAnswer)",
                    "結果：\(attempt.isCorrect ? "正解" : "不正解")",
                    attempt.explanation
                ].joined(separator: "\n")
            }.joined(separator: "\n\n")
            sections.append("## 選択した確認問題\n" + evidence)
        }
        let trimmed = reflection.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { sections.append("## 自分のメモ\n" + trimmed) }
        return sections.joined(separator: "\n\n")
    }
}

/// Separate local draft storage; editing a note never modifies assessment history.
struct NoteDraftStore {
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    private func key(_ lessonID: String) -> String { "teachclear.note.draft." + lessonID }
    func load(lessonID: String) -> String { defaults.string(forKey: key(lessonID)) ?? "" }

    func save(_ text: String, lessonID: String) {
        if text.isEmpty { defaults.removeObject(forKey: key(lessonID)) }
        else { defaults.set(text, forKey: key(lessonID)) }
    }
}


/// Only explicitly written, nonblank local drafts from the current curriculum.
struct NotebookEntry: Identifiable {
    let lesson: PhysicsLesson
    let reflection: String
    var id: String { lesson.id }

    static func entries(topics: [PhysicsLesson], store: NoteDraftStore) -> [Self] {
        var seen = Set<String>()
        return topics.compactMap { topic in
            guard seen.insert(topic.id).inserted else { return nil }
            let draft = store.load(lessonID: topic.id)
            guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return Self(lesson: topic, reflection: draft)
        }
    }

    static func search(_ query: String, entries: [Self]) -> [Self] {
        let terms = query.split(whereSeparator: \.isWhitespace).map(String.init)
        return entries.filter { entry in
            let index = entry.lesson.title + "\n" + entry.reflection
            return terms.allSatisfy { index.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]) != nil }
        }
    }
}
