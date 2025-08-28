import Foundation

protocol AIServiceProtocol {
    func generateResponse(for messages: [ChatMessage], teacher: Teacher) async throws -> ChatMessage
}
