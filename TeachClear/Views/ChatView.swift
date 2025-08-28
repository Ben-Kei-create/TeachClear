
import SwiftUI

struct ChatView: View {
    @StateObject private var viewModel: ChatViewModel

    init(lesson: LessonData) {
        _viewModel = StateObject(wrappedValue: ChatViewModel(topic: lesson.physicsLesson, teacher: .friendly, modelContext: <#ModelContext#>))
    }

    var body: some View {
        VStack {
            ScrollView {
                ScrollViewReader { proxy in
                    VStack(spacing: 12) {
                        ForEach(viewModel.messages) { message in
                            MessageView(message: message) { replyText in
                                viewModel.sendMessage(text: replyText)
                            }
                            .id(message.id)
                        }
                    }
                    .padding()
                    .onChange(of: viewModel.messages) { _ in
                        if let lastMessage = viewModel.messages.last {
                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }
            }
            
            if viewModel.isAITyping {
                HStack {
                    Text("先生が入力中...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal)
            }

            // Suggested Questions
            if !viewModel.suggestedQuestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.suggestedQuestions, id: \.self) { question in
                            Button(action: { viewModel.sendMessage(text: question) }) {
                                Text(question)
                                    .font(.callout)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.green.opacity(0.1)) // Different color for questions
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal)
                }
            }

            ChatInputView(viewModel: viewModel)
        }
        .navigationTitle(viewModel.topic.title) // Changed to viewModel.topic.title
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Text(String(format: "正答率: %.0f%%", viewModel.sessionCorrectRate * 100))
                    .font(.caption)
                    .foregroundColor(viewModel.sessionCorrectRate >= 0.8 ? .green : .red) // Color based on rate
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: NotesView(lesson: lesson.physicsLesson, conversationHistory: viewModel.messages)) {
                    Image(systemName: "book.closed.fill")
                }
            }
        }
        .onAppear {
            if viewModel.messages.isEmpty {
                viewModel.startLesson()
            }
        }
    }
}

struct MessageView: View {
    let message: ChatMessage
    let onReplyTapped: (String) -> Void

    var body: some View {
        VStack(alignment: message.sender == .student ? .trailing : .leading, spacing: 8) {
            // Message Bubble
            HStack {
                if message.sender == .student { Spacer() }
                Text(message.text)
                    .padding(12)
                    .background(bubbleColor)
                    .foregroundColor(textColor)
                    .cornerRadius(16)
                if message.sender == .ai { Spacer() }
            }
            .frame(maxWidth: .infinity, alignment: message.sender == .student ? .trailing : .leading)

            // Suggested Replies - now always shown below the message bubble
            if let replies = message.suggestedReplies, !replies.isEmpty {
                // Use a FlowLayout or similar for better wrapping, but for simplicity,
                // let's use a horizontal scroll view or just a VStack for now.
                // For a school-like design, maybe a structured grid or list of buttons.
                // For now, let's keep them as a horizontal scrollable list of buttons.
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(replies, id: \.self) {
                            reply in
                            Button(action: { onReplyTapped(reply) }) {
                                Text(reply)
                                    .font(.callout)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.blue.opacity(0.1)) // Different color for questions
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal)
                }
            }
        }
    }

    private var bubbleColor: Color {
        switch message.sender {
        case .student:
            return .accentColor
        case .ai:
            return Color(.systemGray5)
        case .system:
            return Color(.systemYellow).opacity(0.5)
        }
    }
    
    private var textColor: Color {
        message.sender == .student ? .white : .primary
    }
}

struct ChatInputView: View {
    @ObservedObject var viewModel: ChatViewModel
    @State private var inputText: String = ""

    var body: some View {
        HStack(spacing: 16) {
            TextField("メッセージを入力...", text: $inputText, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...5)

            Button(action: {
                viewModel.sendMessage(text: inputText)
                inputText = ""
            }) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.largeTitle)
            }
            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding()
        .background(.thinMaterial)
    }
}

struct ChatView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ChatView(lesson: MockData.initialLessons[0]) // Changed to initialLessons
        }
    }
}
