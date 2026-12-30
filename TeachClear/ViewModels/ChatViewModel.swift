import Foundation
import Combine
import SwiftData

/// Bundled practice content, not a generative AI. No network requests.
final class OfflinePhysicsTutorService: AIServiceProtocol {
    struct Exercise {
        let question: String
        let answers: [String]
        let correctIndex: Int
        let explanation: String
    }
    private let topic: PhysicsLesson
    private let exercise: Exercise?

    init(topic: PhysicsLesson) {
        self.topic = topic
        exercise = Self.exercises[topic.id]
    }

    private static let exercises: [String: Exercise] = [
        "force_composition": .init(question: "同じ向きに 3 N と 5 N の力が働くとき合力は？", answers: ["8 N", "2 N", "15 N"], correctIndex: 0, explanation: "同じ向きの力は大きさを足します。3 + 5 = 8 N。"),
        "force_balance": .init(question: "慣性系で物体が静止しているとき、合力は？", answers: ["ゼロ", "重力と等しい", "常に増える"], correctIndex: 0, explanation: "静止または等速直線運動のとき加速度はゼロなので、合力もゼロです。"),
        "action_reaction": .init(question: "作用と反作用はどの物体に働きますか？", answers: ["別々の物体", "同じ物体", "どちらにも働かない"], correctIndex: 0, explanation: "作用と反作用は大きさが等しく向きが逆で、別々の物体に働きます。"),
        "displacement_velocity_acceleration": .init(question: "速度が一定の物体の加速度は？", answers: ["0", "速度と同じ", "常に正"], correctIndex: 0, explanation: "加速度は速度の時間変化率です。一定速度ならゼロになります。"),
        "free_fall": .init(question: "空気抵抗を無視した地表付近の自由落下の加速度は？", answers: ["鉛直下向きに一定", "鉛直上向き", "常にゼロ"], correctIndex: 0, explanation: "空気抵抗を無視すれば、地表付近で重力加速度は鉛直下向きにほぼ一定です。")
    ]

    func generateResponse(for messages: [ChatMessage], teacher: Teacher) async throws -> ChatMessage {
        try Task.checkCancellation()
        let text: String
        var replies: [String]?
        if let last = messages.last(where: { $0.sender == .student }),
           let exercise,
           exercise.answers.contains(last.text) {
            text = exercise.explanation + "\nもう一度確認する場合は、再出題を選んでください。"
            replies = ["再出題"]
        } else if let last = messages.last(where: { $0.sender == .student }), last.text != "再出題" {
            text = "このモードは収録教材の練習です。自由質問のAI回答には対応していません。再出題を選んで確認しましょう。"
            replies = ["再出題"]
        } else if let exercise {
            text = topic.title + "\n" + exercise.question
            replies = exercise.answers
        } else {
            text = topic.lessonDescription ?? "この単元の練習問題はまだ収録されていません。"
        }
        return ChatMessage(id: UUID(), text: text, sender: .ai, tag: nil, timestamp: Date(), suggestedReplies: replies)
    }

    func checkCorrectness(userMessage: ChatMessage, previousAIMessage: ChatMessage) -> Bool? {
        guard let exercise, previousAIMessage.text.hasSuffix(exercise.question),
              exercise.answers.contains(userMessage.text) else { return nil }
        return userMessage.text == exercise.answers[exercise.correctIndex]
    }
}

// --- ChatViewModel ---
@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var isAITyping: Bool = false
    @Published var suggestedQuestions: [String] = []
    @Published var sessionCorrectRate: Float = 0.0
    @Published var acquiredCard: Card? = nil
    
    let topic: PhysicsLesson // Changed type to PhysicsLesson
    let teacher: Teacher
    
    private let aiService: AIServiceProtocol
    private let persistenceService: PersistenceServiceProtocol
    private let cardService: CardServiceProtocol
    
    private let assessment: LearningAssessment
    private let reminderScheduler = ReminderSchedulerImpl()

    init(topic: PhysicsLesson,
         teacher: Teacher,
         aiService: AIServiceProtocol? = nil,
         persistenceService: PersistenceServiceProtocol? = nil,
         cardService: CardServiceProtocol? = nil,
         modelContext: ModelContext) async {
        self.topic = topic
        self.teacher = teacher
        self.aiService = aiService ?? OfflinePhysicsTutorService(topic: topic)
        // Initialize services with modelContext
        self.persistenceService = persistenceService ?? SwiftDataPersistenceService(modelContext: modelContext)
        self.cardService = cardService ?? CardService(modelContext: modelContext)
        self.assessment = LearningAssessment(context: modelContext)
        
        
        sessionCorrectRate = await self.persistenceService.loadLessonResult(for: topic.id)?.score ?? 0
        generateSuggestedQuestions()
    }
    
    var isOfflinePractice: Bool { aiService is OfflinePhysicsTutorService }

    func startLesson() {
        guard !isAITyping else { return }
        isAITyping = true
        Task {
            do {
                let initialPrompt = ChatMessage(id: UUID(), text: teacher.personaPrompt + topic.initialPrompt, sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil)
                let aiResponse = try await aiService.generateResponse(for: [initialPrompt], teacher: teacher)
                messages.append(aiResponse)
            } catch {
                messages.append(ChatMessage(id: UUID(), text: "エラー: \(error.localizedDescription)", sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
            }
            isAITyping = false
        }
    }
    
    func sendMessage(text: String, tag: UnderstandingTag? = nil) {
        guard !isAITyping, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        // Clear previous suggestions
        if let lastMessageIndex = messages.lastIndex(where: { $0.sender == .ai }) {
            messages[lastMessageIndex].suggestedReplies = nil
        }
        
        let userMessage = ChatMessage(
            id: UUID(),
            text: text,
            sender: .student,
            tag: tag,
            timestamp: Date(),
            suggestedReplies: nil
        )
        messages.append(userMessage)
        
        isAITyping = true
        
        Task {
            do {
                // Check correctness for mock service only
                var isCorrect: Bool? = nil
                if let offlineService = aiService as? OfflinePhysicsTutorService,
                   let previousAIMessage = messages.last(where: { $0.sender == .ai }) {
                    isCorrect = offlineService.checkCorrectness(userMessage: userMessage, previousAIMessage: previousAIMessage)
                }
                
                // Get AI response based on full conversation history
                let aiResponse = try await aiService.generateResponse(for: messages, teacher: teacher)
                
                // Update understanding tracking
                if let correct = isCorrect {
                    do {
                        let saved = try assessment.record(topic: topic, correct: correct)
                        sessionCorrectRate = saved.result.score
                        let reminderID = "teachclear.review.\(saved.lesson.id)"
                        reminderScheduler.cancelReminder(identifier: reminderID)
                        if UserDefaults.standard.bool(forKey: "teachclear.notifications.enabled"),
                           let due = saved.lesson.nextReviewDate {
                            let defaults = UserDefaults.standard
                            var components = Calendar.current.dateComponents([.year, .month, .day], from: due)
                            components.hour = defaults.object(forKey: "teachclear.notifications.hour") as? Int ?? 19
                            components.minute = defaults.object(forKey: "teachclear.notifications.minute") as? Int ?? 0
                            if let reviewTime = Calendar.current.date(from: components), reviewTime > Date() {
                                reminderScheduler.scheduleReviewReminder(for: saved.lesson, at: reviewTime)
                            }
                        }
                        if correct, let unlockedCard = cardService.tryUnlockCardBasedOnPerformance(
                            isCorrect: true, totalQuestions: saved.result.totalQuestions) {
                            acquiredCard = unlockedCard
                        }
                        messages.append(ChatMessage(id: UUID(), text: correct ? "正解です！" : "残念、不正解です。",
                                                    sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
                    } catch {
                        messages.append(ChatMessage(id: UUID(), text: "結果を保存できませんでした。再出題してもう一度お試しください。",
                                                    sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
                    }
                }
                
                messages.append(aiResponse)
            } catch {
                messages.append(ChatMessage(id: UUID(), text: "エラー: \(error.localizedDescription)", sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
            }
            isAITyping = false
            generateSuggestedQuestions()
        }
    }

    private func generateSuggestedQuestions() {
        if isOfflinePractice { suggestedQuestions = []; return }
        suggestedQuestions = [
            "もっと詳しく教えてください",
            "別の例を教えてください",
            "なぜそうなるのですか？",
            "この単元の重要ポイントは何ですか？"
        ]
    }
    
    func clearAcquiredCard() {
        acquiredCard = nil
    }
}
