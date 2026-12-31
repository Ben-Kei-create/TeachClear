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
        "6 Ω の抵抗を2本並列につなぐと合成抵抗は？": .init(value: 3, unit: "Ω", tolerance: 0.001)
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
