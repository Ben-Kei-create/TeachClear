
import Foundation
import Combine
import SwiftUI // For UIActivityViewController

@MainActor
class NotesViewModel: ObservableObject {
    @Published var summaryText: String = "ノートを生成中..."
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let notesService: NotesServiceProtocol
    private let lesson: PhysicsLesson
    private let conversationHistory: [ChatMessage]

    init(lesson: PhysicsLesson, conversationHistory: [ChatMessage], notesService: NotesServiceProtocol = NotesService()) {
        self.lesson = lesson
        self.conversationHistory = conversationHistory
        self.notesService = notesService
        
        generateNotes()
    }

    func generateNotes() {
        isLoading = true
        Task {
            do {
                summaryText = await notesService.generateLessonSummary(for: lesson, conversationHistory: conversationHistory)
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
                summaryText = "ノートの生成に失敗しました: \(error.localizedDescription)"
                print("Error generating notes: \(error)")
            }
            isLoading = false
        }
    }
    
    func exportNotes() {
        // This function will trigger the share sheet
        let activityViewController = UIActivityViewController(activityItems: [summaryText], applicationActivities: nil)
        
        // Find the top-most view controller to present from
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {
            rootViewController.present(activityViewController, animated: true, completion: nil)
        }
    }
}
