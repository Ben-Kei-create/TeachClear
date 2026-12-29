import Foundation
import SwiftData
import Testing
@testable import TeachClear

struct TeachClearTests {
    @Test func stableLessonIDPreservesPreviouslyHashedResult() {
        let expected = UUID(uuidString: "A2F0D9EA-0F7D-50D1-F53D-1DA4DBD446B7")
        // Explicit UUIDs are passed through, and text IDs remain deterministic.
        let knownID = UUID(uuidString: "12345678-1234-5678-90AB-CDEF12345678")!
        #expect(LessonIdentity.resultID(for: knownID.uuidString) == knownID)
        #expect(LessonIdentity.resultID(for: "force_balance") == LessonIdentity.resultID(for: "force_balance"))
        #expect(LessonIdentity.resultID(for: "force_balance") != LessonIdentity.resultID(for: "free_fall"))
        #expect(LessonIdentity.resultID(for: "force_balance") == expected)
    }

    @MainActor @Test func namedLessonResultRoundTrip() async throws {
        let container = try ModelContainer(for: LessonResult.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let storage = SwiftDataPersistenceService(modelContext: container.mainContext)
        let id = LessonIdentity.resultID(for: "force_balance")
        await storage.saveLessonResult(LessonResult(id: id, correctAnswers: 3, totalQuestions: 4, lastAttempted: Date()))
        let result = await storage.loadLessonResult(for: "force_balance")
        #expect(result?.correctAnswers == 3)
        #expect(result?.score == 0.75)
        let unrelated = await storage.loadLessonResult(for: "free_fall")
        #expect(unrelated == nil)
    }

    @Test func offlineLessonUsesSelectedTopic() async throws {
        let topic = PhysicsLesson(id: "free_fall", title: "落体の運動", lessonDescription: nil, initialPrompt: "")
        let service = OfflinePhysicsTutorService(topic: topic)
        let response = try await service.generateResponse(for: [], teacher: .friendly)
        #expect(response.text.contains("自由落下"))
        #expect(response.suggestedReplies?.count == 3)
        let answer = ChatMessage(id: UUID(), text: "鉛直下向きに一定", sender: .student, tag: nil, timestamp: Date(), suggestedReplies: nil)
        #expect(service.checkCorrectness(userMessage: answer, previousAIMessage: response) == true)
    }
}
