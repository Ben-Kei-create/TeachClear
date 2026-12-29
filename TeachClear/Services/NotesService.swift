
import Foundation

protocol NotesServiceProtocol {
    func generateLessonSummary(for lesson: PhysicsLesson, conversationHistory: [ChatMessage]) async -> String
}

class NotesService: NotesServiceProtocol {
    func generateLessonSummary(for lesson: PhysicsLesson, conversationHistory: [ChatMessage]) async -> String {
        // For MVP, combine lesson description and a simple summary.
        // Later, this will be AI-generated based on conversation.
        
        var summary = "## \(lesson.title) - 授業ノート\n\n"
        summary += "### 概要\n\(lesson.lessonDescription ?? "この単元の概要はまだありません。")\n\n"
        
        summary += "### 主要な公式・情報\n"
        // This part would ideally come from a structured data source for the lesson
        // For now, hardcode some examples based on the mock lesson
        if lesson.id == "force_balance" {
            summary += "- 力のつり合いの条件: 合力がゼロであること\n"
            summary += "- 作用・反作用の法則: 作用と反作用は常に等しい大きさで逆向きに働く\n"
        } else if lesson.id == "displacement_velocity_acceleration" {
            summary += "- 変位: 位置の変化\n"
            summary += "- 速度: 変位の時間変化率\n"
            summary += "- 加速度: 速度の時間変化率\n"
        } else {
            summary += "- この単元に関する主要な公式や情報はまだありません。\n"
        }
        
        summary += "\n### 会話からの学び\n"
        // Extract key points from conversation history (simplified for MVP)
        let studentMessages = conversationHistory.filter { $0.sender == .student }.map { $0.text }
        let aiMessages = conversationHistory.filter { $0.sender == .ai }.map { $0.text }
        
        if studentMessages.isEmpty && aiMessages.isEmpty {
            summary += "まだ会話がありません。\n"
        } else {
            summary += "生徒の質問:\n" + studentMessages.joined(separator: "\n") + "\n\n"
            summary += "先生の回答:\n" + aiMessages.joined(separator: "\n") + "\n"
        }
        
        return summary
    }
}
