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
    private let exercises: [Exercise]
    private let startingIndex: Int

    init(topic: PhysicsLesson, startingIndex: Int = 0) {
        self.topic = topic
        exercises = Self.questionBank[topic.id] ?? []
        self.startingIndex = max(0, startingIndex)
    }

    static let questionBank: [String: [Exercise]] = [
        "force_composition": [.init(question: "同じ向きに 3 N と 5 N の力が働くとき合力は？", answers: ["8 N", "2 N", "15 N"], correctIndex: 0, explanation: "同じ向きの力は大きさを足します。3 + 5 = 8 N。"), .init(question: "逆向きに 7 N と 3 N が働くとき合力の大きさは？", answers: ["10 N", "4 N", "21 N"], correctIndex: 1, explanation: "逆向きなので差を取り、大きい力の向きに 4 N です。")],
        "force_balance": [.init(question: "慣性系で物体が静止しているとき、合力は？", answers: ["ゼロ", "重力と等しい", "常に増える"], correctIndex: 0, explanation: "静止または等速直線運動のとき加速度はゼロなので、合力もゼロです。"), .init(question: "水平面で右向きに 4 N、物体は静止。水平な摩擦力は？", answers: ["0 N", "右向き 4 N", "左向き 4 N"], correctIndex: 2, explanation: "水平力がつり合うため左向き 4 N です。")],
        "action_reaction": [.init(question: "作用と反作用はどの物体に働きますか？", answers: ["別々の物体", "同じ物体", "どちらにも働かない"], correctIndex: 0, explanation: "作用と反作用は大きさが等しく向きが逆で、別々の物体に働きます。"), .init(question: "机を手で押すとき反作用は？", answers: ["机が手を押す力", "手に働く重力", "机に働く重力"], correctIndex: 0, explanation: "手が机を押す力と机が手を押す力が作用・反作用です。")],
        "displacement_velocity_acceleration": [.init(question: "速度が一定の物体の加速度は？", answers: ["0", "速度と同じ", "常に正"], correctIndex: 0, explanation: "加速度は速度の時間変化率です。一定速度ならゼロになります。"), .init(question: "速度が 2 m/s から 8 m/s まで 3 s で変化。平均加速度は？", answers: ["6 m/s²", "2 m/s²", "3 m/s²"], correctIndex: 1, explanation: "速度変化 6 m/s を時間 3 s で割ると 2 m/s² です。")],
        "free_fall": [.init(question: "空気抵抗を無視した地表付近の自由落下の加速度は？", answers: ["鉛直下向きに一定", "鉛直上向き", "常にゼロ"], correctIndex: 0, explanation: "空気抵抗を無視すれば、地表付近で重力加速度は鉛直下向きにほぼ一定です。"), .init(question: "空気抵抗を無視し静止から 2 s 落下。g = 10 m/s² とすると速さは？", answers: ["5 m/s", "10 m/s", "20 m/s"], correctIndex: 2, explanation: "速さ v = gt = 10 × 2 = 20 m/s です。")],
        "newton_second_law": [.init(question: "質量 2 kg の物体に合力 6 N。加速度は？", answers: ["12 m/s²", "3 m/s²", "6 m/s²"], correctIndex: 1, explanation: "F = ma から a = 6 / 2 = 3 m/s² です。"), .init(question: "同じ合力で質量を2倍にすると加速度は？", answers: ["半分", "2倍", "不変"], correctIndex: 0, explanation: "a = F/m なので質量が2倍になると加速度は半分になります。")],
        "friction": [.init(question: "すべる物体に働く動摩擦力の向きは？", answers: ["重力の向き", "接触面に対する相対運動と逆向き", "必ず右向き"], correctIndex: 1, explanation: "動摩擦力は接触面に対する相対運動を妨げる向きです。"), .init(question: "垂直抗力 20 N、動摩擦係数 0.2。動摩擦力の大きさは？", answers: ["100 N", "20 N", "4 N"], correctIndex: 2, explanation: "動摩擦力の大きさは μN = 0.2 × 20 = 4 N です。")],
        "work_energy": [.init(question: "移動方向に一定の力 5 N が 3 m 働くとき仕事は？", answers: ["15 J", "8 J", "2 J"], correctIndex: 0, explanation: "W = Fx = 5 × 3 = 15 J です。"), .init(question: "質量 2 kg、速さ 3 m/s の物体の運動エネルギーは？", answers: ["6 J", "9 J", "18 J"], correctIndex: 1, explanation: "K = mv²/2 = 2 × 9 / 2 = 9 J です。")],
        "momentum": [.init(question: "質量 3 kg、速度 2 m/s の物体の運動量の大きさは？", answers: ["1.5 kg·m/s", "5 kg·m/s", "6 kg·m/s"], correctIndex: 2, explanation: "p = mv = 3 × 2 = 6 kg·m/s です。"), .init(question: "一定の合力 4 N が 2 s 働くとき力積は？", answers: ["8 N·s", "2 N·s", "6 N·s"], correctIndex: 0, explanation: "力積は FΔt = 4 × 2 = 8 N·s で、運動量の変化に等しいです。")],
        "energy_conservation": [.init(question: "空気抵抗なしで物体が落下すると何が起きる？", answers: ["力学的エネルギーが増加", "位置エネルギーが運動エネルギーへ移る", "運動エネルギーが減少"], correctIndex: 1, explanation: "重力による位置エネルギーの減少分だけ運動エネルギーが増加します。"), .init(question: "質量 1 kg、重力加速度 10 m/s²、基準面より 2 m 上の位置エネルギーは？", answers: ["5 J", "2 J", "20 J"], correctIndex: 2, explanation: "U = mgh = 1 × 10 × 2 = 20 J です。")],
    ]

    func generateResponse(for messages: [ChatMessage], teacher: Teacher) async throws -> ChatMessage {
        try Task.checkCancellation()
        let text: String
        var replies: [String]?
        let last = messages.last(where: { $0.sender == .student })
        let previous = messages.last(where: { $0.sender == .ai })
        if let last, let previous, let exercise = match(previous),
           exercise.answers.contains(last.text) {
            text = exercise.explanation + "\n次の確認問題も解いてみましょう。"
            replies = ["再出題"]
        } else if let last, last.text != "再出題" {
            text = "このモードは収録教材の練習です。自由質問のAI回答には対応していません。再出題を選んで確認しましょう。"
            replies = ["再出題"]
        } else if !exercises.isEmpty {
            let shown = messages.filter { $0.sender == .ai && match($0) != nil }.count
            let exercise = exercises[(startingIndex % exercises.count + shown % exercises.count) % exercises.count]
            text = topic.title + "\n" + exercise.question
            replies = exercise.answers
        } else {
            text = topic.lessonDescription ?? "この単元の練習問題はまだ収録されていません。"
        }
        return ChatMessage(id: UUID(), text: text, sender: .ai, tag: nil, timestamp: Date(), suggestedReplies: replies)
    }

    private func match(_ message: ChatMessage) -> Exercise? {
        exercises.first { message.text == topic.title + "\n" + $0.question }
    }

    func checkCorrectness(userMessage: ChatMessage, previousAIMessage: ChatMessage) -> Bool? {
        guard let exercise = match(previousAIMessage),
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
        // Initialize services with modelContext
        let storage = persistenceService ?? SwiftDataPersistenceService(modelContext: modelContext)
        self.persistenceService = storage
        self.cardService = cardService ?? CardService(modelContext: modelContext)
        self.assessment = LearningAssessment(context: modelContext)
        
        
        let previous = await storage.loadLessonResult(for: topic.id)
        self.aiService = aiService ?? OfflinePhysicsTutorService(topic: topic, startingIndex: previous?.totalQuestions ?? 0)
        sessionCorrectRate = previous?.score ?? 0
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
