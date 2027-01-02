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
    static let numericRetryPrefix = "数値と指定された単位を入力してください。この入力は採点していません。\n"

    private let topic: PhysicsLesson
    private let exercises: [Exercise]
    private let startingIndex: Int

    init(topic: PhysicsLesson, startingIndex: Int = 0) {
        self.topic = topic
        exercises = Self.questionBank[topic.id] ?? []
        self.startingIndex = max(0, startingIndex)
    }

    static let questionBank: [String: [Exercise]] = [
        "force_composition": [.init(question: "同じ向きに 3 N と 5 N の力が働くとき合力は？", answers: ["8 N", "2 N", "15 N"], correctIndex: 0, explanation: "同じ向きの力は大きさを足します。3 + 5 = 8 N。", misconceptions: [1: "同方向の力は引き算しません。", 2: "力の積は合力にはなりません。"]), .init(question: "逆向きに 7 N と 3 N が働くとき合力の大きさは？", answers: ["10 N", "4 N", "21 N"], correctIndex: 1, explanation: "逆向きなので差を取り、大きい力の向きに 4 N です。", misconceptions: [0: "逆向きなので合力は和ではなく差です。", 2: "力の積は合力とは異なります。"]), .init(question: "直交する3 Nと4 Nの力の合力は？", answers: ["7 N", "5 N", "1 N"], correctIndex: 1, explanation: "直交する力は√(3²+4²)=5 N。", misconceptions: [0: "そのまま足せるのは同方向の場合です。", 2: "差を取るのは逆向きの場合です。"])],
        "force_balance": [.init(question: "慣性系で物体が静止しているとき、合力は？", answers: ["ゼロ", "重力と等しい", "常に増える"], correctIndex: 0, explanation: "静止または等速直線運動のとき加速度はゼロなので、合力もゼロです。", misconceptions: [1: "重力が働いても他の力とつり合えば合力ゼロです。", 2: "静止した物体の速度は変化しません。"]), .init(question: "水平面で右向きに 4 N、物体は静止。水平な摩擦力は？", answers: ["0 N", "右向き 4 N", "左向き 4 N"], correctIndex: 2, explanation: "水平力がつり合うため左向き 4 N です。", misconceptions: [0: "摩擦がなければ水平方向の力がつり合いません。", 1: "摩擦力は加えた力と反対向きです。"]), .init(question: "水平面を一定速度で右に進む物体に右向き6 Nの力と摩擦力だけが水平に働く。摩擦力は？", answers: ["左向き6 N", "右向き6 N", "0 N"], correctIndex: 0, explanation: "等速運動なので合力ゼロ。摩擦は左向き6 N。", misconceptions: [1: "同じ向きでは力はつり合いません。", 2: "摩擦がなければ右に加速します。"])],
        "action_reaction": [.init(question: "作用と反作用はどの物体に働きますか？", answers: ["別々の物体", "同じ物体", "どちらにも働かない"], correctIndex: 0, explanation: "作用と反作用は大きさが等しく向きが逆で、別々の物体に働きます。", misconceptions: [1: "作用・反作用は別々の物体に働きます。", 2: "相互作用があるので双方に力が働きます。"]), .init(question: "机を手で押すとき反作用は？", answers: ["机が手を押す力", "手に働く重力", "机に働く重力"], correctIndex: 0, explanation: "手が机を押す力と机が手を押す力が作用・反作用です。", misconceptions: [1: "手に働く重力は地球との別の相互作用です。", 2: "机に働く重力も地球との別の相互作用です。"]), .init(question: "地球が物体を引く重力の反作用は？", answers: ["床が物体を押す力", "物体自身に働く重力", "物体が地球を引く引力"], correctIndex: 2, explanation: "地球と物体の相互作用が作用・反作用です。", misconceptions: [0: "床との相互作用は別です。", 1: "反作用は別の物体に働きます。"])],
        "displacement_velocity_acceleration": [.init(question: "速度が一定の物体の加速度は？", answers: ["0", "速度と同じ", "常に正"], correctIndex: 0, explanation: "加速度は速度の時間変化率です。一定速度ならゼロになります。", misconceptions: [1: "速度と加速度は異なる量です。", 2: "加速度が正なら速度は増加します。"]), .init(question: "速度が 2 m/s から 8 m/s まで 3 s で変化。平均加速度は？", answers: ["6 m/s²", "2 m/s²", "3 m/s²"], correctIndex: 1, explanation: "速度変化 6 m/s を時間 3 s で割ると 2 m/s² です。", misconceptions: [0: "6 m/sは速度の変化量です。時間で割ります。", 2: "速度変化を時間で割ります。"]), .init(question: "出発点から東に5 m、西に2 m移動。東を正とした変位は？", answers: ["7 m", "3 m", "−3 m"], correctIndex: 1, explanation: "変位は終点と出発点の位置の差、5−2=3 m。", misconceptions: [0: "7 mは移動距離です。", 2: "東を正とすると終点の位置は正です。"])],
        "free_fall": [.init(question: "空気抵抗を無視した地表付近の自由落下の加速度は？", answers: ["鉛直下向きに一定", "鉛直上向き", "常にゼロ"], correctIndex: 0, explanation: "空気抵抗を無視すれば、地表付近で重力加速度は鉛直下向きにほぼ一定です。", misconceptions: [1: "重力は地表付近で鉛直下向きです。", 2: "空気抵抗がなくても重力は働きます。"]), .init(question: "空気抵抗を無視し静止から 2 s 落下。g = 10 m/s² とすると速さは？", answers: ["5 m/s", "10 m/s", "20 m/s"], correctIndex: 2, explanation: "速さ v = gt = 10 × 2 = 20 m/s です。", misconceptions: [0: "時間で割らずgに時間を掛けます。", 1: "10 m/sは1秒後の速さです。"]), .init(question: "空気抵抗なし、静止から3 s落下。g=10 m/s²とした落下距離は？", answers: ["45 m", "30 m", "90 m"], correctIndex: 0, explanation: "変位はgt²/2=45 m。", misconceptions: [1: "30は最後の速さの数値です。", 2: "平均の速さは最後の速さの半分です。"])],
        "newton_second_law": [.init(question: "質量 2 kg の物体に合力 6 N。加速度は？", answers: ["12 m/s²", "3 m/s²", "6 m/s²"], correctIndex: 1, explanation: "F = ma から a = 6 / 2 = 3 m/s² です。", misconceptions: [0: "加速度は合力を質量で割ります。", 2: "合力と加速度は異なる量です。"]), .init(question: "同じ合力で質量を2倍にすると加速度は？", answers: ["半分", "2倍", "不変"], correctIndex: 0, explanation: "a = F/m なので質量が2倍になると加速度は半分になります。", misconceptions: [1: "加速度は質量に反比例します。", 2: "質量が増えると同じ合力での加速度は小さくなります。"]), .init(question: "質量4 kgに右向き12 N、左向き4 N。加速度は？", answers: ["右向き4 m/s²", "左向き2 m/s²", "右向き2 m/s²"], correctIndex: 2, explanation: "合力は右8 N。a=8/4=2 m/s²。", misconceptions: [0: "逆向きの力は差を取ります。", 1: "合力は大きい力の向きです。"])],
        "friction": [.init(question: "すべる物体に働く動摩擦力の向きは？", answers: ["重力の向き", "接触面に対する相対運動と逆向き", "必ず右向き"], correctIndex: 1, explanation: "動摩擦力は接触面に対する相対運動を妨げる向きです。", misconceptions: [0: "摩擦力は接触面に沿う力です。", 2: "すべる向きによって摩擦力の向きが変わります。"]), .init(question: "垂直抗力 20 N、動摩擦係数 0.2。動摩擦力の大きさは？", answers: ["100 N", "20 N", "4 N"], correctIndex: 2, explanation: "動摩擦力の大きさは μN = 0.2 × 20 = 4 N です。", misconceptions: [0: "垂直抗力を係数で割らず掛けます。", 1: "垂直抗力と動摩擦力は別の力です。"]), .init(question: "最大静止摩擦力5 Nの面上で静止する物体に水平な3 Nを加えても静止。静止摩擦力の大きさは？", answers: ["5 N", "3 N", "0 N"], correctIndex: 1, explanation: "静止摩擦力は加えた力とつり合う3 Nです。", misconceptions: [0: "5 Nは最大値で常に働く値ではありません。", 2: "加えた力とつり合う摩擦力が必要です。"])],
        "work_energy": [.init(question: "移動方向に一定の力 5 N が 3 m 働くとき仕事は？", answers: ["15 J", "8 J", "2 J"], correctIndex: 0, explanation: "W = Fx = 5 × 3 = 15 J です。", misconceptions: [1: "力と距離を足しても仕事にはなりません。", 2: "変位方向の力と距離を掛けます。"]), .init(question: "質量 2 kg、速さ 3 m/s の物体の運動エネルギーは？", answers: ["6 J", "9 J", "18 J"], correctIndex: 1, explanation: "K = mv²/2 = 2 × 9 / 2 = 9 J です。", misconceptions: [0: "速さを2乗して計算します。", 2: "mv²を2で割ります。"]), .init(question: "物体が水平に4 m移動。鉛直上向き5 Nの力がした仕事は？", answers: ["0 J", "20 J", "−20 J"], correctIndex: 0, explanation: "W=Fx cos90°=0 J。", misconceptions: [1: "移動方向の力成分を使います。", 2: "逆向きではなく直角です。"])],
        "momentum": [.init(question: "質量 3 kg、速度 2 m/s の物体の運動量の大きさは？", answers: ["1.5 kg·m/s", "5 kg·m/s", "6 kg·m/s"], correctIndex: 2, explanation: "p = mv = 3 × 2 = 6 kg·m/s です。", misconceptions: [0: "質量と速さを掛けます。", 1: "質量と速さの単位は異なり足せません。"]), .init(question: "一定の合力 4 N が 2 s 働くとき力積は？", answers: ["8 N·s", "2 N·s", "6 N·s"], correctIndex: 0, explanation: "力積は FΔt = 4 × 2 = 8 N·s で、運動量の変化に等しいです。", misconceptions: [1: "力積は合力を時間で割らず掛けます。", 2: "力と時間を足すことはできません。"]), .init(question: "外力の力積がゼロの二物体系で衝突が起きた。保存する量は？", answers: ["各物体の運動量", "各物体の速さ", "二物体の合計運動量"], correctIndex: 2, explanation: "外力の力積がゼロなら系全体の運動量は保存します。", misconceptions: [0: "個々の運動量は変化します。", 1: "各物体の速さは変化し得ます。"])],
        "energy_conservation": [.init(question: "空気抵抗なしで物体が落下すると何が起きる？", answers: ["力学的エネルギーが増加", "位置エネルギーが運動エネルギーへ移る", "運動エネルギーが減少"], correctIndex: 1, explanation: "重力による位置エネルギーの減少分だけ運動エネルギーが増加します。", misconceptions: [0: "空気抵抗なしなら力学的エネルギーの和は一定です。", 2: "落下すると速さが増え運動エネルギーも増えます。"]), .init(question: "質量 1 kg、重力加速度 10 m/s²、基準面より 2 m 上の位置エネルギーは？", answers: ["5 J", "2 J", "20 J"], correctIndex: 2, explanation: "U = mgh = 1 × 10 × 2 = 20 J です。", misconceptions: [0: "高さと重力加速度の両方を用います。", 1: "2 mは高さであってエネルギーではありません。"]), .init(question: "高さ5 mで静止した物体が落下。空気抵抗なし、g=10 m/s²。地面直前の速さは？", answers: ["50 m/s", "10 m/s", "5 m/s"], correctIndex: 1, explanation: "mgh=mv²/2からv=√100=10 m/s。", misconceptions: [0: "ghは単位質量あたりのエネルギーです。", 2: "高さと速さは単位が異なります。"])],
        "heat_capacity": [.init(question: "比熱 4.2 J/(g·K)、質量 100 g の水の温度を 2 K 上げるのに必要な熱量は？", answers: ["840 J", "420 J", "8.4 J"], correctIndex: 0, explanation: "Q = mcΔT = 100 × 4.2 × 2 = 840 J。熱損失は無視します。", misconceptions: [1: "温度変化 2 K を掛け忘れています。", 2: "水の質量 100 g を掛け忘れています。"]), .init(question: "同じ物質、同じ温度変化で質量を2倍にすると必要な熱量は？", answers: ["半分", "2倍", "変わらない"], correctIndex: 1, explanation: "Q = mcΔT。比熱と温度変化が同じなら熱量は質量に比例します。", misconceptions: [0: "質量と熱量は反比例ではありません。", 2: "比熱が同じでも質量によって熱容量が変わります。"]), .init(question: "同じ熱量を同じ質量の二物体に加える。比熱の大きい物体の温度変化は？（相変化なし）", answers: ["小さい", "大きい", "等しい"], correctIndex: 0, explanation: "ΔT=Q/(mc)より比熱が大きいほど温度変化は小さい。", misconceptions: [1: "比熱が大きいほど温度上昇に多くの熱が必要です。", 2: "比熱が異なれば温度変化も異なります。"])],
        "thermal_equilibrium": [.init(question: "温度の異なる物体を接触させたとき、外部との熱交換がなければ正味の熱はどちらへ移る？", answers: ["低温から高温", "両方とも同じ量失う", "高温から低温"], correctIndex: 2, explanation: "自発的な正味の熱移動は高温側から低温側へ起こります。", misconceptions: [0: "自発的には逆向きの正味の熱移動は起こりません。", 1: "外部と熱交換しないなら片方の失った熱はもう片方が受け取ります。"]), .init(question: "二つの物体が熱平衡に達すると何が等しい？", answers: ["温度", "質量", "内部エネルギー"], correctIndex: 0, explanation: "熱平衡では温度が等しく、正味の熱移動がありません。", misconceptions: [1: "質量は熱平衡の条件ではありません。", 2: "内部エネルギーは質量や物質にも依存するため等しいとは限りません。"]), .init(question: "同じ物質の等しい質量（20 ℃と60 ℃）を混ぜる。熱損失・相変化なし、比熱一定とすると平衡温度は？", answers: ["80 ℃", "20 ℃", "40 ℃"], correctIndex: 2, explanation: "同じ熱容量なので温度の平均40 ℃です。", misconceptions: [0: "温度を足すのではなく熱量の保存を考えます。", 1: "低温側は熱を受け取ります。"])],
        "wave_speed": [.init(question: "波長 2 m、振動数 3 Hz の進行波の速さは？", answers: ["1.5 m/s", "5 m/s", "6 m/s"], correctIndex: 2, explanation: "v = fλ = 3 × 2 = 6 m/s です。", misconceptions: [0: "波長で振動数を割るのではなく掛けます。", 1: "振動数と波長は単位が異なり足せません。"]), .init(question: "速さ一定の媒質で振動数を2倍にすると波長は？", answers: ["2倍", "半分", "不変"], correctIndex: 1, explanation: "λ = v/f。速さが一定なら波長は振動数に反比例します。", misconceptions: [0: "速さが一定なら振動数が増えるほど波長は短くなります。", 2: "速さと振動数の両方で波長が決まります。"]), .init(question: "周期0.25 sの波の振動数は？", answers: ["0.25 Hz", "4 Hz", "2 Hz"], correctIndex: 1, explanation: "f=1/T=1/0.25=4 Hz。", misconceptions: [0: "周期は一回の振動時間です。", 2: "周期の逆数を計算します。"])],
        "wave_reflection": [.init(question: "弦の固定端で波が反射するとき、変位の向きは？", answers: ["反転する", "同じ", "反射しない"], correctIndex: 0, explanation: "理想的な固定端では変位が常にゼロになるよう、反射波の変位が反転します。", misconceptions: [1: "同じ向きの反射では端の変位をゼロに保てません。", 2: "固定端でも波は反射します。"]), .init(question: "理想的な弦の自由端で反射するとき変位は？", answers: ["反転する", "消える", "反転しない"], correctIndex: 2, explanation: "自由端では変位が反転せず反射します。固定端との違いに注意しましょう。", misconceptions: [0: "反転するのは固定端の場合です。", 1: "理想的な自由端でも反射波は生じます。"]), .init(question: "理想的な弦の固定端そのものの変位は？", answers: ["常にゼロ", "常に最大", "時間とともに増える"], correctIndex: 0, explanation: "固定端は動かないので変位ゼロ。", misconceptions: [1: "最大なら端が動いています。", 2: "反射中も固定条件が保たれます。"])],
        "ohms_law": [.init(question: "抵抗 3 Ω に電圧 6 V を加えると電流は？", answers: ["18 A", "2 A", "0.5 A"], correctIndex: 1, explanation: "I = V/R = 6/3 = 2 A。抵抗が一定とします。", misconceptions: [0: "電圧と抵抗を掛けるのではなく、電圧を抵抗で割ります。", 2: "抵抗を電圧で割ると逆数になります。"]), .init(question: "抵抗一定で電圧を2倍にすると電流は？", answers: ["2倍", "半分", "不変"], correctIndex: 0, explanation: "オームの法則に従う抵抗では I = V/R なので電流は電圧に比例します。", misconceptions: [1: "電流は電圧に反比例しません。", 2: "抵抗が一定でも電圧が変われば電流が変わります。"]), .init(question: "抵抗8 Ωに0.5 Aが流れる。両端の電圧は？", answers: ["16 V", "0.0625 V", "4 V"], correctIndex: 2, explanation: "V=IR=0.5×8=4 V。", misconceptions: [0: "抵抗を電流で割るのではなく掛けます。", 1: "電流を抵抗で割りません。"])],
        "series_parallel": [.init(question: "2 Ω と 3 Ω を直列につなぐと合成抵抗は？", answers: ["1.2 Ω", "5 Ω", "6 Ω"], correctIndex: 1, explanation: "直列では合成抵抗 R = R₁ + R₂ = 2 + 3 = 5 Ω です。", misconceptions: [0: "1.2 Ω は並列の場合の合成抵抗です。", 2: "直列では抵抗の積でなく和を求めます。"]), .init(question: "6 Ω の抵抗を2本並列につなぐと合成抵抗は？", answers: ["12 Ω", "6 Ω", "3 Ω"], correctIndex: 2, explanation: "1/R = 1/6 + 1/6 = 1/3 より R = 3 Ω です。", misconceptions: [0: "12 Ω は直列の場合です。", 1: "電流の通り道が増えるため合成抵抗は一本より小さくなります。"]), .init(question: "4 Ωと8 Ωの抵抗を並列に電源へ接続する。同じ電圧で電流が大きいのは？", answers: ["8 Ω", "4 Ω", "等しい"], correctIndex: 1, explanation: "並列では電圧が同じ。I=V/Rより4 Ωに2倍の電流が流れます。", misconceptions: [0: "同じ電圧なら抵抗が大きいほど電流は小さいです。", 2: "並列で等しいのは電圧です。"])],
    ]

    func generateResponse(for messages: [ChatMessage], teacher: Teacher) async throws -> ChatMessage {
        try Task.checkCancellation()
        let text: String
        var replies: [String]?
        let last = messages.last(where: { $0.sender == .student })
        let previous = messages.last(where: { $0.sender == .ai })
        if let last, let previous, let selection = selection(userMessage: last, previousAIMessage: previous) {
            text = selection.explanation + "\n次の確認問題も解いてみましょう。"
            replies = ["再出題"]
        } else if let last, last.text != "再出題", let previous, let exercise = match(previous),
                  NumericPracticeRule.catalog[exercise.question] != nil {
            text = Self.numericRetryPrefix + topic.title + "\n" + exercise.question
            replies = exercise.answers
        } else if let last, last.text != "再出題" {
            text = "このモードは収録教材の練習です。自由質問のAI回答には対応していません。再出題を選んで確認しましょう。"
            replies = ["再出題"]
        } else if !exercises.isEmpty {
            let shown = messages.filter { $0.sender == .ai && !$0.text.hasPrefix(Self.numericRetryPrefix) && match($0) != nil }.count
            let exercise = exercises[(startingIndex % exercises.count + shown % exercises.count) % exercises.count]
            text = topic.title + "\n" + exercise.question
            replies = exercise.answers
        } else {
            text = topic.lessonDescription ?? "この単元の練習問題はまだ収録されていません。"
        }
        return ChatMessage(id: UUID(), text: text, sender: .ai, tag: nil, timestamp: Date(), suggestedReplies: replies)
    }

    private func match(_ message: ChatMessage) -> Exercise? {
        exercises.first {
            let prompt = topic.title + "\n" + $0.question
            return message.text == prompt || message.text == Self.numericRetryPrefix + prompt
        }
    }

    func selection(userMessage: ChatMessage, previousAIMessage: ChatMessage) -> PracticeSelection? {
        guard let exercise = match(previousAIMessage) else { return nil }
        let correct = exercise.answers[exercise.correctIndex]
        if let feedback = exercise.feedback(for: userMessage.text) {
            return PracticeSelection(question: exercise.question, selectedAnswer: userMessage.text,
                                     correctAnswer: correct, explanation: feedback)
        }
        guard let rule = NumericPracticeRule.catalog[exercise.question],
              let parsed = rule.parse(userMessage.text) else { return nil }
        let isCorrect = rule.isCorrect(parsed)
        // Decimal/alias variants of an authored distractor deserve the same specific
        // misconception explanation. Match values exactly, not merely nearby guesses.
        let matchedDistractor = exercise.answers.enumerated().first { index, option in
            index != exercise.correctIndex && rule.parse(option)?.value == parsed.value
        }?.element
        let answer = isCorrect ? correct : (matchedDistractor ?? parsed.canonical)
        let feedback = exercise.feedback(for: answer) ??
            "不正解：\(answer)。\n正解：\(correct)。\n" + exercise.explanation
        return PracticeSelection(question: exercise.question, selectedAnswer: answer,
                                 correctAnswer: correct, explanation: feedback)
    }

    func checkCorrectness(userMessage: ChatMessage, previousAIMessage: ChatMessage) -> Bool? {
        selection(userMessage: userMessage, previousAIMessage: previousAIMessage)?.isCorrect
    }

    func question(for message: ChatMessage) -> String? { match(message)?.question }

    func numericRule(for message: ChatMessage) -> NumericPracticeRule? {
        guard let exercise = match(message) else { return nil }
        return NumericPracticeRule.catalog[exercise.question]
    }

}

/// Stores only the shipped question stem and presentation time, never learner text.
@MainActor
final class PendingPracticeStore {
    struct Marker: Codable {
        let question: String
        let presentedAt: Date
    }

    static let live: PendingPracticeStore = {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--teachclear-ui-test") {
            return PendingPracticeStore(defaults: nil)
        }
        #endif
        return PendingPracticeStore(defaults: .standard)
    }()

    private let defaults: UserDefaults?
    private let key = "teachclear.pendingPractice.v1"
    private var markers: [String: Marker]

    init(defaults: UserDefaults?) {
        self.defaults = defaults
        markers = defaults?.data(forKey: key).flatMap {
            try? JSONDecoder().decode([String: Marker].self, from: $0)
        } ?? [:]
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(markers) { defaults?.set(data, forKey: key) }
    }

    func mark(topicID: String, question: String, now: Date = Date()) {
        markers[topicID] = Marker(question: question, presentedAt: now)
        persist()
    }

    func clear(topicID: String, question: String) {
        guard markers[topicID]?.question == question else { return }
        markers.removeValue(forKey: topicID)
        persist()
    }

    func clearAll() { markers.removeAll(); persist() }

    func resume(topicID: String, questions: [String], attempts: [PracticeAttempt]) -> String? {
        guard let marker = markers[topicID], questions.contains(marker.question),
              !attempts.contains(where: {
                  $0.topicID == topicID && $0.question == marker.question && $0.answeredAt >= marker.presentedAt
              }) else { return nil }
        return marker.question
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
    private let pendingStore: PendingPracticeStore?
    private(set) var resumedPendingQuestion = false
    private let reminderScheduler = ReminderSchedulerImpl()

    init(topic: PhysicsLesson,
         teacher: Teacher,
         aiService: AIServiceProtocol? = nil,
         persistenceService: PersistenceServiceProtocol? = nil,
         cardService: CardServiceProtocol? = nil,
         modelContext: ModelContext,
         preferredQuestion: String? = nil,
         pendingStore: PendingPracticeStore? = nil) async throws {
        self.topic = topic
        self.teacher = teacher
        self.pendingStore = pendingStore
        // Initialize services with modelContext
        let storage = persistenceService ?? SwiftDataPersistenceService(modelContext: modelContext)
        self.persistenceService = storage
        self.cardService = cardService ?? CardService(modelContext: modelContext)
        self.assessment = LearningAssessment(context: modelContext)
        
        
        let previous = try await storage.loadLessonResult(for: topic.id)
        var startingIndex = previous?.totalQuestions ?? 0
        let topicID = topic.id
        let questions = OfflinePhysicsTutorService.questionBank[topicID] ?? []
        let attemptDescriptor = FetchDescriptor<PracticeAttempt>(predicate: #Predicate { $0.topicID == topicID })
        let attempts = try modelContext.fetch(attemptDescriptor)
        startingIndex = LearningAssessment.startingQuestionIndex(questions: questions.map(\.question),
                                                                  attempts: attempts, fallback: startingIndex)
        if let preferredQuestion, let index = questions.firstIndex(where: { $0.question == preferredQuestion }) {
            startingIndex = index
        } else if aiService == nil, let pending = pendingStore?.resume(topicID: topicID,
                     questions: questions.map(\.question), attempts: attempts),
                  let index = questions.firstIndex(where: { $0.question == pending }) {
            startingIndex = index
            resumedPendingQuestion = true
        }
        self.aiService = aiService ?? OfflinePhysicsTutorService(topic: topic, startingIndex: startingIndex)
        sessionCorrectRate = previous?.score ?? 0
        generateSuggestedQuestions()
    }
    
    var isOfflinePractice: Bool { aiService is OfflinePhysicsTutorService }

    var numericRule: NumericPracticeRule? {
        guard !isAITyping, let service = aiService as? OfflinePhysicsTutorService,
              let message = messages.last, message.sender == .ai else { return nil }
        return service.numericRule(for: message)
    }

    func startLesson() {
        guard !isAITyping else { return }
        isAITyping = true
        Task {
            do {
                let initialPrompt = ChatMessage(id: UUID(), text: teacher.personaPrompt + topic.initialPrompt, sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil)
                let aiResponse = try await aiService.generateResponse(for: [initialPrompt], teacher: teacher)
                messages.append(aiResponse)
                rememberQuestion(aiResponse)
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
                        pendingStore?.clear(topicID: topic.id, question: selection.question)
                        sessionCorrectRate = saved.result.score
                        let reminderID = "teachclear.review.\(saved.lesson.id)"
                        reminderScheduler.cancelReminder(identifier: reminderID)
                        if UserDefaults.standard.bool(forKey: "teachclear.notifications.enabled"),
                           let due = saved.lesson.nextReviewDate {
                            let defaults = UserDefaults.standard
                            let hour = defaults.object(forKey: "teachclear.notifications.hour") as? Int ?? 19
                            let minute = defaults.object(forKey: "teachclear.notifications.minute") as? Int ?? 0
                            if let reviewTime = ReviewReminderDate.next(due: due, hour: hour, minute: minute) {
                                reminderScheduler.scheduleReviewReminder(for: saved.lesson, at: reviewTime)
                            }
                        }
                        if let unlockedCards = try? cardService.refreshEarnedCards(), let card = unlockedCards.first {
                            acquiredCard = card
                        }
                        let review = saved.needsCoverage ? "最終復習を完了するには、まだ最新回答で正解していない確認問題を解きましょう。" : saved.lesson.nextReviewDate.map { "次回復習：\($0.formatted(date: .abbreviated, time: .omitted))" } ?? "予定された復習を完了しました。"
                        messages.append(ChatMessage(id: UUID(), text: review,
                                                    sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
                    } catch {
                        messages.append(ChatMessage(id: UUID(), text: "結果を保存できませんでした。再出題してもう一度お試しください。",
                                                    sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
                    }
                }
                
                messages.append(aiResponse)
                rememberQuestion(aiResponse)
            } catch {
                messages.append(ChatMessage(id: UUID(), text: "エラー: \(error.localizedDescription)", sender: .system, tag: nil, timestamp: Date(), suggestedReplies: nil))
            }
            isAITyping = false
            generateSuggestedQuestions()
        }
    }

    private func rememberQuestion(_ response: ChatMessage) {
        guard let service = aiService as? OfflinePhysicsTutorService,
              let question = service.question(for: response) else { return }
        pendingStore?.mark(topicID: topic.id, question: question)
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
