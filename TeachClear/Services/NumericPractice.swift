import Foundation

/// Rules are explicitly attached to authored calculation questions. Unrecognized free
/// text is never interpreted as a number or stored as a graded answer.
struct NumericPracticeRule {
    let value: Double
    let unit: String
    let tolerance: Double

    static let catalog: [String: Self] = [
        "同じ向きに 3 N と 5 N の力が働くとき合力は？": .init(value: 8, unit: "N", tolerance: 0.001),
        "逆向きに 7 N と 3 N が働くとき合力の大きさは？": .init(value: 4, unit: "N", tolerance: 0.001),
        "空気抵抗を無視し静止から 2 s 落下。g = 10 m/s² とすると速さは？": .init(value: 20, unit: "m/s", tolerance: 0.001),
        "質量 2 kg の物体に合力 6 N。加速度は？": .init(value: 3, unit: "m/s²", tolerance: 0.001),
        "質量 2 kg、速さ 3 m/s の物体の運動エネルギーは？": .init(value: 9, unit: "J", tolerance: 0.001),
        "波長 2 m、振動数 3 Hz の進行波の速さは？": .init(value: 6, unit: "m/s", tolerance: 0.001),
        "抵抗 3 Ω に電圧 6 V を加えると電流は？": .init(value: 2, unit: "A", tolerance: 0.001),
        "2 Ω と 3 Ω を直列につなぐと合成抵抗は？": .init(value: 5, unit: "Ω", tolerance: 0.001),
        "6 Ω の抵抗を2本並列につなぐと合成抵抗は？": .init(value: 3, unit: "Ω", tolerance: 0.001),
        "直交する3 Nと4 Nの力の合力は？": .init(value: 5, unit: "N", tolerance: 0.001),
        "速度が 2 m/s から 8 m/s まで 3 s で変化。平均加速度は？": .init(value: 2, unit: "m/s²", tolerance: 0.001),
        "出発点から東に5 m、西に2 m移動。東を正とした変位は？": .init(value: 3, unit: "m", tolerance: 0.001),
        "空気抵抗なし、静止から3 s落下。g=10 m/s²とした落下距離は？": .init(value: 45, unit: "m", tolerance: 0.001),
        "垂直抗力 20 N、動摩擦係数 0.2。動摩擦力の大きさは？": .init(value: 4, unit: "N", tolerance: 0.001),
        "最大静止摩擦力5 Nの面上で静止する物体に水平な3 Nを加えても静止。静止摩擦力の大きさは？": .init(value: 3, unit: "N", tolerance: 0.001),
        "移動方向に一定の力 5 N が 3 m 働くとき仕事は？": .init(value: 15, unit: "J", tolerance: 0.001),
        "物体が水平に4 m移動。鉛直上向き5 Nの力がした仕事は？": .init(value: 0, unit: "J", tolerance: 0.001),
        "質量 3 kg、速度 2 m/s の物体の運動量の大きさは？": .init(value: 6, unit: "kg·m/s", tolerance: 0.001),
        "一定の合力 4 N が 2 s 働くとき力積は？": .init(value: 8, unit: "N·s", tolerance: 0.001),
        "質量 1 kg、重力加速度 10 m/s²、基準面より 2 m 上の位置エネルギーは？": .init(value: 20, unit: "J", tolerance: 0.001),
        "高さ5 mで静止した物体が落下。空気抵抗なし、g=10 m/s²。地面直前の速さは？": .init(value: 10, unit: "m/s", tolerance: 0.001),
        "比熱 4.2 J/(g·K)、質量 100 g の水の温度を 2 K 上げるのに必要な熱量は？": .init(value: 840, unit: "J", tolerance: 0.001),
        "同じ物質の等しい質量（20 ℃と60 ℃）を混ぜる。熱損失・相変化なし、比熱一定とすると平衡温度は？": .init(value: 40, unit: "℃", tolerance: 0.001),
        "周期0.25 sの波の振動数は？": .init(value: 4, unit: "Hz", tolerance: 0.001),
        "抵抗8 Ωに0.5 Aが流れる。両端の電圧は？": .init(value: 4, unit: "V", tolerance: 0.001)
    ]

    struct Parsed {
        let value: Double
        let canonical: String
    }

    func parse(_ input: String) -> Parsed? {
        guard input.count <= 40 else { return nil }
        let normalized = (input.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? input)
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: "m/s^2", with: "m/s²")
            .replacingOccurrences(of: "kg*m/s", with: "kg·m/s")
            .replacingOccurrences(of: "N*s", with: "N·s")
            .replacingOccurrences(of: "°C", with: "℃")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalized.hasSuffix(unit) else { return nil }
        let number = normalized.dropLast(unit.count).trimmingCharacters(in: .whitespaces)
        guard number.range(of: #"^[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?$"#,
                           options: .regularExpression) != nil,
              let parsed = Double(number), parsed.isFinite, abs(parsed) <= 1e12 else { return nil }
        return Parsed(value: parsed, canonical: String(parsed) + " " + unit)
    }

    func isCorrect(_ parsed: Parsed) -> Bool { abs(parsed.value - value) <= tolerance }
}
