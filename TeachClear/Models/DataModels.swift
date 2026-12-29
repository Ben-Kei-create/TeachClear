import Foundation
import CryptoKit
import SwiftData // Import SwiftData

// MARK: - PhysicsLesson
// This struct will be embedded within LessonData, so it needs to be Codable
struct PhysicsLesson: Identifiable, Codable, Hashable {
    let id: String // Unique ID for the lesson (e.g., "f1", "f2")
    let title: String
    let lessonDescription: String? // Renamed from 'description' to avoid SwiftData conflicts
    let initialPrompt: String // Initial prompt for the AI
}

// Preserve the original result-ID mapping for existing stored results.
enum LessonIdentity {
    static func resultID(for id: String) -> UUID {
        if let uuid = UUID(uuidString: id) { return uuid }
        let b = Array(SHA256.hash(data: Data(id.utf8)).prefix(16))
        return UUID(uuid: (b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7],
                           b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15]))
    }
}

// MARK: - PhysicsUnit
// This struct is used for curriculum loading, not directly stored as @Model
struct PhysicsUnit: Identifiable, Codable, Hashable {
    let id: String // Unique ID for the unit (e.g., "force", "friction")
    let title: String
    let lessons: [PhysicsLesson] // Lessons within this unit
}

// MARK: - PhysicsDomain
// This struct is used for curriculum loading, not directly stored as @Model
struct PhysicsDomain: Identifiable, Codable, Hashable {
    let id: String // Unique ID for the domain (e.g., "mechanics", "electromagnetism")
    let title: String
    let iconName: String // SFSymbol name for the domain
    let units: [PhysicsUnit] // Units within this domain
}

// MARK: - LessonData
@Model // Mark as a SwiftData model
class LessonData: Identifiable {
    var id: UUID // Must be var for @Model
    var name: String // This will now be lesson.title
    var progress: Float    // 0.0 .. 1.0
    var isCompleted: Bool
    var physicsLesson: PhysicsLesson // Changed from topic: Topic, must be var for @Model
    var lastStudied: Date?
    var reviewLevel: Int
    var nextReviewDate: Date?

    // Initializer for @Model class
    init(id: UUID, name: String, progress: Float, isCompleted: Bool, physicsLesson: PhysicsLesson, lastStudied: Date?, reviewLevel: Int, nextReviewDate: Date?) {
        self.id = id
        self.name = name
        self.progress = progress
        self.isCompleted = isCompleted
        self.physicsLesson = physicsLesson
        self.lastStudied = lastStudied
        self.reviewLevel = reviewLevel
        self.nextReviewDate = nextReviewDate
    }
}

// MARK: - ChatMessage (Not a @Model, used for chat history)
struct ChatMessage: Identifiable, Equatable, Codable { // Added Codable for persistence
    let id: UUID
    let text: String
    let sender: Sender
    let tag: UnderstandingTag?
    let timestamp: Date
    var suggestedReplies: [String]?
}

enum Sender: String, Codable, Equatable {
    case student
    case ai
    case system
}

enum UnderstandingTag: String, Codable, Equatable {
    case question
    case summary
    case unclear
}


// MARK: - Teacher (Not a @Model, used for persona)
enum Teacher: String, CaseIterable, Codable {
    case logical = "論理派"
    case friendly = "フレンドリー派"
    case strict = "厳しめ派"

    var iconName: String {
        switch self {
        case .logical:
            return "brain.head.profile"
        case .friendly:
            return "face.smiling"
        case .strict:
            return "eyebrows"
        }
    }

    var personaPrompt: String {
        switch self {
        case .logical:
            return "あなたは論理的で、段階的に物事を説明する教師です。"
        case .friendly:
            return "あなたは親しみやすく、生徒を励ましながら教えるフレンドリーな教師です。"
        case .strict:
            return "あなたは少し厳格で、正確さと規律を重んじる教師です。"
        }
    }
}

// MARK: - LessonResult
@Model // Mark as a SwiftData model
class LessonResult: Identifiable {
    var id: UUID // Corresponds to LessonData id, must be var
    var correctAnswers: Int
    var totalQuestions: Int
    var lastAttempted: Date
    
    // Initializer for @Model class
    init(id: UUID, correctAnswers: Int, totalQuestions: Int, lastAttempted: Date) {
        self.id = id
        self.correctAnswers = correctAnswers
        self.totalQuestions = totalQuestions
        self.lastAttempted = lastAttempted
    }

    var score: Float {
        guard totalQuestions > 0 else { return 0 }
        return Float(correctAnswers) / Float(totalQuestions)
    }
}

// MARK: - CardType
enum CardType: String, Codable, CaseIterable {
    case formula = "公式"
    case character = "偉人"
    case event = "イベント"
    case element = "元素"
}

// MARK: - Card
@Model // Mark as a SwiftData model
class Card: Identifiable {
    var id: UUID // Must be var
    var name: String             // カード名（例：ニュートン）
    var type: CardType
    var rarity: Int              // 星の数など (1-5)
    var imageName: String?       // キャラ/イベント/元素は画像, 公式はnil
    var cardDescription: String  // Renamed from 'description' to avoid SwiftData conflicts
    var formulaText: String?     // 公式カード用に大きく表示する式
    var isUnlocked: Bool = false

    // Initializer for @Model class
    init(id: UUID, name: String, type: CardType, rarity: Int, imageName: String?, cardDescription: String, formulaText: String?, isUnlocked: Bool = false) {
        self.id = id
        self.name = name
        self.type = type
        self.rarity = rarity
        self.imageName = imageName
        self.cardDescription = cardDescription
        self.formulaText = formulaText
        self.isUnlocked = isUnlocked
    }
}
