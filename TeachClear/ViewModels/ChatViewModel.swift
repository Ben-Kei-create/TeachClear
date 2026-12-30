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
        var misconceptions: [Int: String] = [:]

        func feedback(for answer: String) -> String? {
            guard let index = answers.firstIndex(of: answer) else { return nil }
            if index == correctIndex { return "正解：\(answers[correctIndex])。\n" + explanation }
            let reason = misconceptions[index] ?? "選んだ答えと正解の違いを、次の解説で確認しましょう。"
            return "不正解：\(answer)。\n正解：\(answers[correctIndex])。\n" + reason + "\n" + explanation
        }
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
        "heat_capacity": [.init(question: "比熱 4.2 J/(g·K)、質量 100 g の水の温度を 2 K 上げるのに必要な熱量は？", answers: ["840 J", "420 J", "8.4 J"], correctIndex: 0, explanation: "Q = mcΔT = 100 × 4.2 × 2 = 840 J。熱損失は無視します。", misconceptions: [1: "温度変化 2 K を掛け忘れています。", 2: "水の質量 100 g を掛け忘れています。"]), .init(question: "同じ物質、同じ温度変化で質量を2倍にすると必要な熱量は？", answers: ["半分", "2倍", "変わらない"], correctIndex: 1, explanation: "Q = mcΔT。比熱と温度変化が同じなら熱量は質量に比例します。", misconceptions: [0: "質量と熱量は反比例ではありません。", 2: "比熱が同じでも質量によって熱容量が変わります。"])],
        "thermal_equilibrium": [.init(question: "温度の異なる物体を接触させたとき、外部との熱交換がなければ正味の熱はどちらへ移る？", answers: ["低温から高温", "両方とも同じ量失う", "高温から低温"], correctIndex: 2, explanation: "自発的な正味の熱移動は高温側から低温側へ起こります。", misconceptions: [0: "自発的には逆向きの正味の熱移動は起こりません。", 1: "外部と熱交換しないなら片方の失った熱はもう片方が受け取ります。"]), .init(question: "二つの物体が熱平衡に達すると何が等しい？", answers: ["温度", "質量", "内部エネルギー"], correctIndex: 0, explanation: "熱平衡では温度が等しく、正味の熱移動がありません。", misconceptions: [1: "質量は熱平衡の条件ではありません。", 2: "内部エネルギーは質量や物質にも依存するため等しいとは限りません。"])],
        "wave_speed": [.init(question: "波長 2 m、振動数 3 Hz の進行波の速さは？", answers: ["1.5 m/s", "5 m/s", "6 m/s"], correctIndex: 2, explanation: "v = fλ = 3 × 2 = 6 m/s です。", misconceptions: [0: "波長で振動数を割るのではなく掛けます。", 1: "振動数と波長は単位が異なり足せません。"]), .init(question: "速さ一定の媒質で振動数を2倍にすると波長は？", answers: ["2倍", "半分", "不変"], correctIndex: 1, explanation: "λ = v/f。速さが一定なら波長は振動数に反比例します。", misconceptions: [0: "速さが一定なら振動数が増えるほど波長は短くなります。", 2: "速さと振動数の両方で波長が決まります。"])],
        "wave_reflection": [.init(question: "弦の固定端で波が反射するとき、変位の向きは？", answers: ["反転する", "同じ", "反射しない"], correctIndex: 0, explanation: "理想的な固定端では変位が常にゼロになるよう、反射波の変位が反転します。", misconceptions: [1: "同じ向きの反射では端の変位をゼロに保てません。", 2: "固定端でも波は反射します。"]), .init(question: "理想的な弦の自由端で反射するとき変位は？", answers: ["反転する", "消える", "反転しない"], correctIndex: 2, explanation: "自由端では変位が反転せず反射します。固定端との違いに注意しましょう。", misconceptions: [0: "反転するのは固定端の場合です。", 1: "理想的な自由端でも反射波は生じます。"])],
        "ohms_law": [.init(question: "抵抗 3 Ω に電圧 6 V を加えると電流は？", answers: ["18 A", "2 A", "0.5 A"], correctIndex: 1, explanation: "I = V/R = 6/3 = 2 A。抵抗が一定とします。", misconceptions: [0: "電圧と抵抗を掛けるのではなく、電圧を抵抗で割ります。", 2: "抵抗を電圧で割ると逆数になります。"]), .init(question: "抵抗一定で電圧を2倍にすると電流は？", answers: ["2倍", "半分", "不変"], correctIndex: 0, explanation: "オームの法則に従う抵抗では I = V/R なので電流は電圧に比例します。", misconceptions: [1: "電流は電圧に反比例しません。", 2: "抵抗が一定でも電圧が変われば電流が変わります。"])],
        "series_parallel": [.init(question: "2 Ω と 3 Ω を直列につなぐと合成抵抗は？", answers: ["1.2 Ω", "5 Ω", "6 Ω"], correctIndex: 1, explanation: "直列では合成抵抗 R = R₁ + R₂ = 2 + 3 = 5 Ω です。", misconceptions: [0: "1.2 Ω は並列の場合の合成抵抗です。", 2: "直列では抵抗の積でなく和を求めます。"]), .init(question: "6 Ω の抵抗を2本並列につなぐと合成抵抗は？", answers: ["12 Ω", "6 Ω", "3 Ω"], correctIndex: 2, explanation: "1/R = 1/6 + 1/6 = 1/3 より R = 3 Ω です。", misconceptions: [0: "12 Ω は直列の場合です。", 1: "電流の通り道が増えるため合成抵抗は一本より小さくなります。"])],
    ]

    func generateResponse(for messages: [ChatMessage], teacher: Teacher) async throws -> ChatMessage {
        try Task.checkCancellation()
        let text: String
        var replies: [String]?
        let last = messages.last(where: { $0.sender == .student })
        let previous = messages.last(where: { $0.sender == .ai })
        if let last, let previous, let exercise = match(previous),
           let feedback = exercise.feedback(for: last.text) {
            text = feedback + "\n次の確認問題も解いてみましょう。"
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

    func selection(userMessage: ChatMessage, previousAIMessage: ChatMessage) -> PracticeSelection? {
        guard let exercise = match(previousAIMessage),
              let feedback = exercise.feedback(for: userMessage.text) else { return nil }
        return PracticeSelection(question: exercise.question, selectedAnswer: userMessage.text,
                                 correctAnswer: exercise.answers[exercise.correctIndex], explanation: feedback)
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
        var startingIndex = previous?.totalQuestions ?? 0
        let topicID = topic.id
        let questions = OfflinePhysicsTutorService.questionBank[topicID] ?? []
        let attemptDescriptor = FetchDescriptor<PracticeAttempt>(predicate: #Predicate { $0.topicID == topicID })
        if let attempts = try? modelContext.fetch(attemptDescriptor),
           let preferred = LearningAssessment.preferredQuestion(from: attempts, validQuestions: Set(questions.map(\.question))),
           let index = questions.firstIndex(where: { $0.question == preferred }) {
            startingIndex = index
        }
        self.aiService = aiService ?? OfflinePhysicsTutorService(topic: topic, startingIndex: startingIndex)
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
                var selection: PracticeSelection? = nil
                if let offlineService = aiService as? OfflinePhysicsTutorService,
                   let previousAIMessage = messages.last(where: { $0.sender == .ai }) {
                    selection = offlineService.selection(userMessage: userMessage, previousAIMessage: previousAIMessage)
                }
                
                // Get AI response based on full conversation history
                let aiResponse = try await aiService.generateResponse(for: messages, teacher: teacher)
                
                // Update understanding tracking
                if let selection {
                    let correct = selection.isCorrect
                    do {
                        let saved = try assessment.record(topic: topic, correct: correct, selection: selection)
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
                        let review = saved.lesson.nextReviewDate.map { "次回復習：\($0.formatted(date: .abbreviated, time: .omitted))" } ?? "予定された復習を完了しました。"
                        messages.append(ChatMessage(id: UUID(), text: review,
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
