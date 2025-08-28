import Foundation

struct MockData {
    // This will be loaded from JSON, but for now, we need a way to get all lessons
    // for HomeViewModel and ProgressViewModel.
    // In a real app, this would be managed by a central data store.

    static func getAllPhysicsLessons(from domains: [PhysicsDomain]) -> [PhysicsLesson] {
        var allLessons: [PhysicsLesson] = []
        for domain in domains {
            for unit in domain.units {
                allLessons.append(contentsOf: unit.lessons)
            }
        }
        return allLessons
    }
    
    // Placeholder for initial lessons if needed before full curriculum load
    // This will be removed once the curriculum is fully integrated everywhere.
    static let initialLessons: [LessonData] = [
        // Example: A single lesson for initial display
        LessonData(
            id: UUID(),
            name: "力のつり合い入門",
            progress: 0.0,
            isCompleted: false,
            physicsLesson: PhysicsLesson(id: "force_balance", title: "力のつり合い", lessonDescription: "物体が静止または等速運動する条件を学びます。", initialPrompt: "力のつり合いについて学びましょう。"),
            lastStudied: nil,
            reviewLevel: 0,
            nextReviewDate: nil
        )
    ]
    
    // Sample cards for testing
    static let sampleCards: [Card] = [
        Card(
            id: UUID(),
            name: "ニュートンの第一法則",
            type: .formula,
            rarity: 3,
            imageName: nil,
            cardDescription: "慣性の法則とも呼ばれ、物体は外力が働かない限り静止または等速直線運動を続ける",
            formulaText: "F = 0 → a = 0",
            isUnlocked: true
        ),
        Card(
            id: UUID(),
            name: "アイザック・ニュートン",
            type: .character,
            rarity: 5,
            imageName: "newton",
            cardDescription: "古典力学の基礎を築いた偉大な物理学者・数学者",
            formulaText: nil,
            isUnlocked: false
        )
    ]
}
