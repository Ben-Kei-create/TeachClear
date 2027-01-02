import Foundation

/// Authored reference material stays separate from the persisted LessonData schema.
struct LessonGuide {
    let objective: String
    let principle: String
    let formula: String?
    let conditions: String
    let prerequisites: [String]

    static let catalog: [String: Self] = [
        "force_composition": .init(objective: "同じ直線上に働く力の合力を、向きに注意して求められる。",
            principle: "力は大きさと向きを持ちます。同方向なら加算し、逆方向なら大きさの差を求めて大きい方の向きを採用します。",
            formula: "F合 = F₁ + F₂（符号付き）", conditions: "同一直線上の力で、正の向きを先に定めます。斜めの力はベクトルを成分に分けます。", prerequisites: []),
        "force_balance": .init(objective: "静止・等速直線運動と合力ゼロの関係を説明できる。",
            principle: "力が働いていても合力がゼロなら速度は変化しません。静止している物体に力がないとは限りません。",
            formula: "ΣF = 0", conditions: "慣性系で並進運動を考える場合。回転のつり合いには力のモーメントも必要です。", prerequisites: ["force_composition"]),
        "action_reaction": .init(objective: "作用・反作用のペアと、同じ物体に働くつり合いの力を区別できる。",
            principle: "作用・反作用は別々の物体に働くので、一つの物体の合力として相殺されるわけではありません。",
            formula: "F_AB = −F_BA（ベクトル）", conditions: "物体 A と B の相互作用を考えます。矢印の方向と力を受ける物体を確認してください。", prerequisites: ["force_balance"]),
        "displacement_velocity_acceleration": .init(objective: "変位、速度、加速度の違いを単位とともに説明できる。",
            principle: "平均速度は変位を時間で割った量、平均加速度は速度の変化を時間で割った量です。",
            formula: "v平均 = Δx/Δt、a平均 = Δv/Δt", conditions: "一次元運動で符号付きの値を使用。距離と変位、速さと速度は区別します。", prerequisites: []),
        "newton_second_law": .init(objective: "質量・合力・加速度を運動方程式から計算できる。",
            principle: "同じ質量なら合力が大きいほど加速度が大きく、同じ合力なら質量が大きいほど加速度が小さくなります。",
            formula: "ΣF = ma", conditions: "慣性系、質量が一定の物体。F は個別の力ではなく合力です。単位は N、kg、m/s²。", prerequisites: ["force_composition", "displacement_velocity_acceleration"]),
        "friction": .init(objective: "静止摩擦と動摩擦を区別し、動摩擦力の大きさを求められる。",
            principle: "静止摩擦は必要な大きさに変化し最大値を持ちます。動摩擦はすべる相対運動を妨げます。",
            formula: "f静 ≤ μ静N、f動 = μ動N", conditions: "簡単な乾燥摩擦モデルを用います。N は垂直抗力で、常に mg とは限りません。", prerequisites: ["force_balance", "newton_second_law"]),
        "free_fall": .init(objective: "重力による等加速度運動の速さを求められる。",
            principle: "自由落下では重力加速度は地表付近でほぼ一定です。静止から落とすと下向きの速さが時間に比例して増えます。",
            formula: "v = gt（静止から落下）", conditions: "空気抵抗を無視し、地表付近で下向きを正とします。g ≈ 9.8 m/s²。", prerequisites: ["displacement_velocity_acceleration", "newton_second_law"]),
        "work_energy": .init(objective: "一定の力の仕事と物体の運動エネルギーを計算できる。",
            principle: "移動方向の力成分がする仕事を考えます。合力の仕事は運動エネルギーの変化に等しくなります。",
            formula: "W = Fx cosθ、K = mv²/2", conditions: "W の式は一定の力と変位について。θ は力と変位のなす角。エネルギーの単位は J。", prerequisites: ["newton_second_law"]),
        "momentum": .init(objective: "運動量と力積の関係を説明し、一定の合力の力積を求められる。",
            principle: "運動量は向きを持ちます。合力による力積は運動量の変化に等しくなります。",
            formula: "p = mv、Δp = FΔt（合力一定）", conditions: "一次元では符号をそろえます。運動量は kg·m/s、力積は N·s。", prerequisites: ["newton_second_law"]),
        "energy_conservation": .init(objective: "重力による位置エネルギーと運動エネルギーの変換を説明できる。",
            principle: "重力だけが仕事をする場合、運動エネルギーと重力による位置エネルギーの和が一定です。",
            formula: "U = mgh、K + U = 一定", conditions: "地表付近で g を一定とし、空気抵抗など非保存力の仕事は無視します。位置の基準面を定めます。", prerequisites: ["work_energy", "free_fall"]),
        "heat_capacity": .init(objective: "物体の質量・比熱・温度変化から熱量を求められる。",
            principle: "比熱は単位質量の温度を 1 K 上げるのに必要な熱量です。熱容量は物体全体についての量です。",
            formula: "Q = mcΔT", conditions: "相変化がなく比熱が一定。比熱の質量単位と m を一致させます。温度差の K と ℃ の値は同じです。", prerequisites: []),
        "thermal_equilibrium": .init(objective: "熱の正味の移動方向と熱平衡の条件を説明できる。",
            principle: "温度差があると熱は正味で高温から低温へ移ります。熱平衡になると温度が等しくなります。",
            formula: nil, conditions: "接触によって熱交換でき、外部との熱交換のない系を考えます。温度が等しくても内部エネルギーは同じとは限りません。", prerequisites: ["heat_capacity"]),
        "wave_speed": .init(objective: "波長・振動数・波の速さを関係式で求められる。",
            principle: "波の一周期の間に波形は一波長進みます。振動数は一秒あたりの振動回数です。",
            formula: "v = fλ、f = 1/T", conditions: "周期的な進行波について。v は波の伝わる速さで、媒質の粒子の速さとは異なります。", prerequisites: []),
        "wave_reflection": .init(objective: "弦の固定端と自由端の反射による位相の違いを説明できる。",
            principle: "固定端では変位が反転し、自由端では変位が反転せずに反射します。",
            formula: nil, conditions: "理想的な弦端での変位を考えます。音波などの異なる量の反射とは区別します。", prerequisites: ["wave_speed"]),
        "ohms_law": .init(objective: "一定の抵抗における電圧・電流・抵抗を計算できる。",
            principle: "電圧が大きいほど電流は大きく、抵抗が大きいほど同じ電圧でも電流は小さくなります。",
            formula: "V = IR", conditions: "温度などの条件を一定に保つオーム性抵抗。単位は V、A、Ω。", prerequisites: []),
        "series_parallel": .init(objective: "二つの抵抗を直列・並列接続したときの合成抵抗を求められる。",
            principle: "直列回路では各抵抗の電流が同じ、並列回路では各抵抗の両端の電圧が同じです。",
            formula: "直列 R = R₁ + R₂、並列 1/R = 1/R₁ + 1/R₂", conditions: "理想的な導線とオーム性抵抗を仮定。並列の合成抵抗は最小の枝抵抗より小さくなります。", prerequisites: ["ohms_law"])
    ]

    /// Plain-language readings of the exact authored relationships. These are also
    /// used by screen readers, so ambiguous superscripts, Greek letters and units
    /// are not left to pronunciation heuristics.
    static let formulaReadings: [String: String] = [
        "force_composition": "合力は、正の向きを決めたうえで二つの力を符号付きで足したものです。力の単位はニュートン。",
        "force_balance": "物体に働くすべての力のベクトルの和がゼロです。",
        "action_reaction": "物体AからBへ働く力と、BからAへ働く力は、大きさが等しく向きが逆です。",
        "displacement_velocity_acceleration": "平均速度は変位を経過時間で割ったもの。平均加速度は速度の変化量を経過時間で割ったもの。単位はそれぞれメートル毎秒、メートル毎秒毎秒。",
        "newton_second_law": "合力は質量と加速度の積です。単位は合力がニュートン、質量がキログラム、加速度がメートル毎秒毎秒。",
        "friction": "静止摩擦力の大きさは静止摩擦係数と垂直抗力の積以下。動摩擦力の大きさは動摩擦係数と垂直抗力の積。式中のNは垂直抗力の記号です。",
        "free_fall": "静止から落下した速さは、重力加速度と経過時間の積です。時間は秒、速さはメートル毎秒。",
        "work_energy": "仕事は力の大きさ、変位の大きさ、両者のなす角のコサインの積。運動エネルギーは質量と速さの二乗の積の半分。どちらもジュール。",
        "momentum": "運動量は質量と速度の積。合力が一定のとき運動量の変化は合力と作用時間の積。運動量はキログラムメートル毎秒、力積はニュートン秒。",
        "energy_conservation": "重力による位置エネルギーは質量、重力加速度、基準からの高さの積。力学的エネルギーが保存される条件では、運動エネルギーと位置エネルギーの和が一定。",
        "heat_capacity": "熱量は質量、比熱、温度変化の積。質量の単位は比熱とそろえ、温度差はケルビンでもセルシウス度でも同じ値です。",
        "wave_speed": "波の伝わる速さは振動数と波長の積。振動数は周期の逆数です。単位はそれぞれメートル毎秒、ヘルツ、メートル、秒。",
        "ohms_law": "電圧は電流と抵抗の積。電圧の単位はボルト、電流はアンペア、抵抗はオーム。",
        "series_parallel": "直列では合成抵抗が各抵抗の和。並列では合成抵抗の逆数が各抵抗の逆数の和。抵抗の単位はオーム。"
    ]

    /// Prerequisite edges must point to known lessons and cannot form a cycle.
    static func isValid(_ guides: [String: Self], lessonIDs: Set<String>) -> Bool {
        guard Set(guides.keys) == lessonIDs else { return false }
        var visiting = Set<String>()
        var visited = Set<String>()
        func visit(_ id: String) -> Bool {
            if visiting.contains(id) { return false }
            if visited.contains(id) { return true }
            guard let guide = guides[id], !guide.objective.isEmpty, !guide.principle.isEmpty,
                  !guide.conditions.isEmpty, Set(guide.prerequisites).count == guide.prerequisites.count else { return false }
            visiting.insert(id)
            for prerequisite in guide.prerequisites {
                guard visit(prerequisite) else { return false }
            }
            visiting.remove(id)
            visited.insert(id)
            return true
        }
        return lessonIDs.allSatisfy { visit($0) }
    }
}


/// One-dimensional worked diagrams. Positive values point right; arrow lengths use
/// the same linear scale for the two forces and their resultant within each example.
struct ForceDiagram {
    let title: String
    let first: Int
    let second: Int
    let explanation: String
    var resultant: Int { first + second }
    var scale: Int { max(1, abs(first), abs(second), abs(resultant)) }

    static let catalog: [String: [Self]] = [
        "force_composition": [
            .init(title: "逆向きの力", first: -2, second: 6,
                  explanation: "右を正とすると −2 + 6 = 4 N。合力は右向き。")
        ],
        "force_balance": [
            .init(title: "つり合う水平力", first: -5, second: 5,
                  explanation: "−5 + 5 = 0 N。水平の合力がゼロなら水平加速度もゼロです。")
        ]
    ]

    func directionText(_ value: Int) -> String {
        if value == 0 { return "0 N（向きなし）" }
        return "\(abs(value)) N（" + (value > 0 ? "右向き" : "左向き") + "）"
    }
}


/// Self-explanation is formative and intentionally not graded or recorded.
struct ReasoningPrompt {
    let situation: String
    let checkpoints: [String]
    let explanation: String

    static let catalog: [String: Self] = [
        "force_composition": .init(situation: "右向きの力を 1 N、左向きの力も 1 N 増やしたら、元の合力は変わる？ 理由を説明しよう。",
            checkpoints: ["正の向きを決めた", "左右の増分を符号付きで考えた"], explanation: "右を正にすると増分は +1 N と −1 N。和は 0 N なので、元の合力は変わりません。"),
        "force_balance": .init(situation: "水平な道を一定の速度で走る自転車。前向きの駆動力と抵抗力だけが水平方向に働くとき、両者の大きさはどうなる？",
            checkpoints: ["速度一定と加速度ゼロを結びつけた", "同じ向きでなく反対向きの力を考えた"], explanation: "加速度がゼロなので水平の合力はゼロ。駆動力と抵抗力は大きさが等しく、向きが反対です。"),
        "action_reaction": .init(situation: "二人が摩擦の小さい床で互いを押して離れた。重い人と軽い人が互いに及ぼす力の大きさは違う？",
            checkpoints: ["二人を別々の物体として扱った", "力の大きさと加速度を区別した"], explanation: "互いに及ぼす力は大きさが等しく逆向きです。同じ力でも質量が違えば加速度の大きさは異なります。"),
        "displacement_velocity_acceleration": .init(situation: "家から東へ歩いて家に戻った。出発から帰宅までの平均速度と平均の速さはどう違う？",
            checkpoints: ["変位と移動距離を区別した", "時間で割る量を区別した"], explanation: "変位はゼロなので平均速度はゼロ。移動距離は正なので平均の速さは正です。"),
        "newton_second_law": .init(situation: "質量の異なる二台の台車に同じ加速度を与えたい。どちらに大きな合力が必要？",
            checkpoints: ["F = ma の F は合力と確認した", "同じ加速度で質量を比較した"], explanation: "加速度が同じなら合力の大きさは質量に比例します。重い台車ほど大きな合力が必要です。"),
        "friction": .init(situation: "固定された机の上で箱をゆっくり押す。箱が動き出す前に押す力を少し強くした。静止摩擦力はどうなる？",
            checkpoints: ["静止摩擦力は一定とは限らないと考えた", "運動状態と水平の合力を結びつけた"], explanation: "箱が静止している間は押す力と逆向きに同じ大きさで働きます。最大静止摩擦力を超えるまでは押す力とともに増えます。"),
        "free_fall": .init(situation: "空気抵抗がない場所で、同じ高さから質量の異なる二つの球を同時に静かに落とす。着地時刻はどうなる？",
            checkpoints: ["初速度と高さが同じことを確認した", "重力加速度は質量によらないと考えた"], explanation: "地表付近で同じ重力加速度を受け、初速度と落下距離も同じなので同時に着地します。"),
        "work_energy": .init(situation: "一定の速さで水平に動く荷物を、真上に向かって支え続けた。この上向きの力は水平移動に仕事をする？",
            checkpoints: ["力の向きと変位の向きを分けた", "角度が 90 度であると確認した"], explanation: "上向きの力と水平変位は直角です。W = Fx cosθ で cos90° = 0 なので、この力の仕事はゼロです。"),
        "momentum": .init(situation: "外力の力積が無視できる二台の台車が衝突した。片方の運動量が右向きに増えたら、もう片方はどう変わる？",
            checkpoints: ["二台を合わせた系を選んだ", "運動量の変化を符号付きで考えた"], explanation: "系の全運動量は一定なので、もう片方は同じ大きさだけ左向きに変化します。"),
        "energy_conservation": .init(situation: "同じ高さから静止した球が、摩擦のない急な坂と緩い坂をそれぞれ下る。終点の高さが同じなら終点の速さは？",
            checkpoints: ["初めと終わりの高さを比較した", "摩擦のない条件を確認した"], explanation: "重力位置エネルギーの減少量は同じで、力学的エネルギーが保存されるため終点の速さは同じです。到着時刻まで同じとは限りません。"),
        "heat_capacity": .init(situation: "同じ物質で質量だけ異なる二つの試料に、同じ熱量を加える。どちらの温度変化が大きい？（相変化・熱損失なし、比熱一定）",
            checkpoints: ["熱量と比熱が同じことを確認した", "温度変化と質量の関係を式で考えた"], explanation: "ΔT = Q/(mc) なので質量の小さい試料ほど温度変化が大きくなります。"),
        "thermal_equilibrium": .init(situation: "同じ温度にある、質量が異なる二つの物体を接触させる。質量差だけで正味の熱移動は起きる？",
            checkpoints: ["温度と内部エネルギーを区別した", "熱の正味移動は温度差で考えた"], explanation: "熱平衡では正味の熱移動はありません。質量が違って内部エネルギーが異なることと、温度差があることは別です。"),
        "wave_speed": .init(situation: "同じ弦を同じ張力で振動させ、できる波の波長を半分にしたい。波の速さが変わらないとき振動数をどう調整する？",
            checkpoints: ["媒質中の波の速さは一定とした", "v = fλ の積を一定にした"], explanation: "波長を半分にするには振動数を 2 倍にします。媒質の粒子の移動速度を 2 倍にするという意味ではありません。"),
        "wave_reflection": .init(situation: "理想的な弦の上向きの山が固定端へ進む。反射後に端が動かないことと波の変位の向きをどう結びつける？",
            checkpoints: ["固定端の変位はゼロとした", "入射波と反射波の重ね合わせを考えた"], explanation: "端では入射波と反射波の変位が打ち消し合う必要があるので、反射する波の変位は反転します。"),
        "ohms_law": .init(situation: "温度が変わらないオーム性抵抗で電圧を 3 倍にした。電流と抵抗の値はどう変わる？",
            checkpoints: ["抵抗が一定の条件を確認した", "V = IR を電流について考えた"], explanation: "I = V/R なので電流は 3 倍。抵抗の値はその条件では一定です。"),
        "series_parallel": .init(situation: "理想的な電源に並列接続された二つの抵抗の片方を切り離す。残った抵抗の電流と電源から流れ出る全電流は？",
            checkpoints: ["残った枝の電圧は変わらないと考えた", "枝電流と全電流を区別した"], explanation: "残った抵抗の電圧も抵抗値も変わらないため枝電流は同じ。切り離した枝の分だけ全電流は減ります。")
    ]
}
