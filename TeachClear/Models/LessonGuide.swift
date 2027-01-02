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
