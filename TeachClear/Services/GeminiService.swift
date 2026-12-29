import Foundation

class GeminiService: AIServiceProtocol {
    private let apiKey: String
    private let modelName: String
    private let baseURL: String

    init(apiKey: String, modelName: String, baseURL: String = "https://generativelanguage.googleapis.com/v1beta/models/") {
        self.apiKey = apiKey
        self.modelName = modelName
        self.baseURL = baseURL
    }

    func generateResponse(for messages: [ChatMessage], teacher: Teacher) async throws -> ChatMessage {
        // Construct the request body for Gemini API
        var contents: [[String: Any]] = []
        
        // Add system instruction for persona
        contents.append([
            "role": "user",
            "parts": [["text": "あなたは高校物理の教師です。生徒の質問に答えてください。あなたのペルソナ: \(teacher.personaPrompt)"]]
        ])
        contents.append([
            "role": "model",
            "parts": [["text": "はい、承知いたしました。"]]
        ])

        // Convert ChatMessage history to Gemini API format
        for message in messages {
            var role: String
            switch message.sender {
            case .student:
                role = "user"
            case .ai:
                role = "model"
            case .system:
                // System messages are internal, not sent to Gemini directly as a role
                // For simplicity, let's just skip system messages for now in the API call
                continue
            }
            
            contents.append([
                "role": role,
                "parts": [["text": message.text]]
            ])
        }
        
        // Ensure the last message is from the user to get a model response
        if let lastMessage = messages.last, lastMessage.sender == .ai {
            // If the last message was from AI, add an empty user turn to prompt for next AI response
            contents.append(["role": "user", "parts": [["text": ""]]])
        }

        let requestBody: [String: Any] = [
            "contents": contents
        ]
        
        let generatedText = try await generateText(requestBody: requestBody)
        
        // For now, no suggested replies or correctness check from Gemini
        return ChatMessage(
            id: UUID(),
            text: generatedText,
            sender: .ai,
            tag: nil,
            timestamp: Date(),
            suggestedReplies: nil
        )
    }
    
    // --- Actual Gemini API Call ---
    func generateText(requestBody: [String: Any]) async throws -> String {
        guard let url = URL(string: "\(baseURL)\(modelName):generateContent") else {
            throw APIError.invalidURL
        }
        
        let jsonData = try JSONSerialization.data(withJSONObject: requestBody)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.timeoutInterval = 30
        request.httpBody = jsonData
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw APIError.invalidResponse("HTTP request failed")
        }
        
        // Parse the JSON response
        if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
           let candidates = json["candidates"] as? [[String: Any]],
           let firstCandidate = candidates.first,
           let content = firstCandidate["content"] as? [String: Any],
           let parts = content["parts"] as? [[String: Any]],
           let firstPart = parts.first,
           let text = firstPart["text"] as? String {
            return text
        } else {
            throw APIError.invalidResponse("Failed to parse Gemini response.")
        }
    }
    
    enum APIError: Error, LocalizedError {
        case invalidURL
        case invalidResponse(String)
        case noData
        
        var errorDescription: String? {
            switch self {
            case .invalidURL: return "Invalid API URL."
            case .invalidResponse(let message): return "Invalid API response: \(message)"
            case .noData: return "No data received from API."
            }
        }
    }
}
