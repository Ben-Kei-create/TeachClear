
import SwiftUI

struct NotesView: View {
    @StateObject private var viewModel: NotesViewModel

    init(lesson: PhysicsLesson, conversationHistory: [ChatMessage]) {
        _viewModel = StateObject(wrappedValue: NotesViewModel(lesson: lesson, conversationHistory: conversationHistory))
    }

    var body: some View {
        VStack {
            if viewModel.isLoading {
                ProgressView("ノートを生成中...")
            } else if let errorMessage = viewModel.errorMessage {
                Text("エラー: \(errorMessage)")
                    .foregroundColor(.red)
            } else {
                ScrollView {
                    Text(viewModel.summaryText)
                        .font(.body)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            
            Spacer()
            
            Button(action: {
                viewModel.exportNotes()
            }) {
                Label("ノートをエクスポート", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding()
        }
        .navigationTitle("授業ノート")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct NotesView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            NotesView(lesson: MockData.initialLessons[0].physicsLesson, conversationHistory: [
                ChatMessage(id: UUID(), text: "こんにちは！", sender: .ai, tag: nil, timestamp: Date(), suggestedReplies: nil),
                ChatMessage(id: UUID(), text: "こんにちは！", sender: .student, tag: nil, timestamp: Date(), suggestedReplies: nil),
                ChatMessage(id: UUID(), text: "力のつり合いについて学びましょう。", sender: .ai, tag: nil, timestamp: Date(), suggestedReplies: nil)
            ])
        }
    }
}
