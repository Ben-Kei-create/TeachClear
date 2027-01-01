import Foundation

/// Educational routes for cards whose corresponding curriculum is actually shipped.
struct CardLearningReference {
    let topicIDs: [String]
    let workedExample: String?

    static let catalog: [String: Self] = [
        "newton_law": .init(topicIDs: ["newton_second_law"],
            workedExample: "質量 2 kg の物体に右向き 6 N の合力が働くと、a = F/m = 3 m/s²（右向き）。"),
        "ohm_law": .init(topicIDs: ["ohms_law", "series_parallel"],
            workedExample: "抵抗 4 Ω に 8 V を加えると、I = V/R = 8/4 = 2 A。"),
        "work": .init(topicIDs: ["work_energy", "energy_conservation"],
            workedExample: "変位方向に 5 N が働き 3 m 移動すると W = 5×3×cos0° = 15 J。"),
        "newton": .init(topicIDs: ["force_balance", "action_reaction", "newton_second_law"], workedExample: nil)
    ]

    static func forCard(id: UUID) -> Self? {
        catalog.first { LessonIdentity.resultID(for: "teachclear.card.\($0.key)") == id }?.value
    }

    static func isValid(topicIDs: Set<String>, cardKeys: Set<String>) -> Bool {
        Set(catalog.keys).isSubset(of: cardKeys) &&
        catalog.values.allSatisfy { reference in
            !reference.topicIDs.isEmpty &&
            Set(reference.topicIDs).count == reference.topicIDs.count &&
            Set(reference.topicIDs).isSubset(of: topicIDs)
        }
    }
}
