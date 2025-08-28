import Foundation
import Combine
import SwiftData
import CryptoKit // 追加

// --- Updated MockPhysicsTutorService to conform to AIServiceProtocol ---
class MockPhysicsTutorService: AIServiceProtocol {
    private var script: [(text: String, replies: [String]?, correctAnswerIndex: Int?)] = [
        ("こんにちは！今日は「力のつり合い」について学びましょう。準備はいいですか？", ["はい、お願いします！", "まだです"], 0), // Added correct answer for initial question
        ("素晴らしい！では、まず質問です。物体が静止している時、その物体に働く力はどうなっていますか？", ["合力はゼロである", "力は働いていない", "分からない"], 0),
        ("その通り！合力はゼロ、つまり力がつり合っている状態ですね。では、次のステップに進みましょう。", nil, nil),
        ("では、斜面に置かれた物体が静止している場合、どのような力が働いていますか？", ["重力", "垂直抗力", "摩擦力", "すべて"], 3),
        ("よくできました！重力、垂直抗力、摩擦力の3つがバランスしていますね。", nil, nil),
        ("今日のレッスンはここまでです。よく頑張りました！", nil, nil) // Final message
    ]
    
    private var currentScriptIndex: Int = 0 // Keep track of script progress for mock

    func generateResponse(for messages: [ChatMessage], teacher: Teacher) async throws -> ChatMessage {
        try? await Task.sleep(nanoseconds: 1_000_000_000) // Simulate network delay

        // In a real AI, this would analyze the messages and generate a response.
        // For mock, we just follow the script.
        
        let aiMessage: ChatMessage
        if currentScriptIndex < script.count {
            let scriptItem = script[currentScriptIndex]
            aiMessage = ChatMessage(
                id: UUID(),
                text: scriptItem.text,
                sender: .ai,
                tag: nil,
                timestamp: Date(),
                suggestedReplies: scriptItem.replies
            )
            currentScriptIndex += 1
        } else {
            aiMessage = ChatMessage(
                id: UUID(),
                text: "これ以上スクリプトがありません。",
                sender: .ai,
                tag: nil,
                timestamp: Date(),
                suggestedReplies: nil
            )
        }
        return aiMessage
    }
    
    // Helper to check correctness for mock service
    func checkCorrectness(userMessage: ChatMessage, previousAIMessage: ChatMessage) -> Bool? {
        guard let previousScriptIndex = script.firstIndex(where: { $0.text == previousAIMessage.text }),
              previousScriptIndex < script.count else { return nil }
        
        let scriptItem = script[previousScriptIndex]
        
        if let correctIdx = scriptItem.correctAnswerIndex,
           let suggestedReplies = scriptItem.replies,
           correctIdx < suggestedReplies.count {
            return userMessage.text == suggestedReplies[correctIdx]
        }
        return nil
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
    
    private var currentLessonResult: LessonResult // Tracks understanding for the current session

    init(topic: PhysicsLesson,
         teacher: Teacher,
         aiService: AIServiceProtocol = MockPhysicsTutorService(),
         persistenceService: PersistenceServiceProtocol? = nil,
         cardService: CardServiceProtocol? = nil,
         modelContext: ModelContext) async {
        self.topic = topic
        self.teacher = teacher
        self.aiService = aiService
        // Initialize services with modelContext
        self.persistenceService = persistenceService ?? SwiftDataPersistenceService(modelContext: modelContext)
        self.cardService = cardService ?? CardService(modelContext: modelContext) // <#ModelContext#> を modelContext に変更
        
        
        // Convert String ID to UUID using a deterministic approach
        let lessonUUID = UUID(uuidString: topic.id) ?? {
            // Create a deterministic UUID from the string ID
            let data = topic.id.data(using: .utf8) ?? Data()
            let hash = SHA256.hash(data: data) // 修正
            // Use first 16 bytes to create UUID
            let uuidBytes = Array(hash.prefix(16))
            return UUID(uuid: (
                uuidBytes[0], uuidBytes[1], uuidBytes[2], uuidBytes[3],
                uuidBytes[4], uuidBytes[5], uuidBytes[6], uuidBytes[7],
                uuidBytes[8], uuidBytes[9], uuidBytes[10], uuidBytes[11],
                uuidBytes[12], uuidBytes[13], uuidBytes[14], uuidBytes[15]
            ))
        }()
        
        // Use the UUID string representation for persistence service
        self.currentLessonResult = await self.persistenceService.loadLessonResult(for: lessonUUID.uuidString) ??
                                   LessonResult(id: lessonUUID, correctAnswers: 0, totalQuestions: 0, lastAttempted: Date())
        
        generateSuggestedQuestions()
    }
    
    func startLesson() {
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
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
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
                if let mockService = aiService as? MockPhysicsTutorService,
                   let previousAIMessage = messages.last(where: { $0.sender == .ai }) {
                    isCorrect = mockService.checkCorrectness(userMessage: userMessage, previousAIMessage: previousAIMessage)
                }
                
                // Get AI response based on full conversation history
                let aiResponse = try await aiService.generateResponse(for: messages, teacher: teacher)
                
                // Update understanding tracking
                if let correct = isCorrect {
                    currentLessonResult.totalQuestions += 1
                    if correct {
                        currentLessonResult.correctAnswers += 1
                        messages.append(ChatMessage(id: UUID(), text: "正解です！", sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
                        
                        // Try to unlock a card on correct answer
                        if let unlockedCard = cardService.tryUnlockCardBasedOnPerformance(isCorrect: true, totalQuestions: currentLessonResult.totalQuestions) {
                            acquiredCard = unlockedCard
                        }
                    } else {
                        messages.append(ChatMessage(id: UUID(), text: "残念、不正解です。", sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
                    }
                    currentLessonResult.lastAttempted = Date()
                    await persistenceService.saveLessonResult(currentLessonResult)
                    
                    // Update session correct rate
                    sessionCorrectRate = currentLessonResult.score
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
