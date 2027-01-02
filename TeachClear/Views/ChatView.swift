
import SwiftUI
import SwiftData

struct ChatView: View {
    let lesson: LessonData
    var preferredQuestion: String? = nil
    @Environment(\.modelContext) private var modelContext
    @AppStorage("teachclear.selectedTeacher") private var selectedTeacher = Teacher.friendly.rawValue
    @State private var viewModel: ChatViewModel?
    @State private var loadFailed = false
    @State private var retryCount = 0

    var body: some View {
        Group {
            if let viewModel {
                ChatContentView(viewModel: viewModel)
            } else if loadFailed {
                VStack(spacing: 12) {
                    Text("学習記録を読み込めませんでした。")
                        .font(.headline)
                    Text("記録を初期化せず停止しました。再試行してください。")
                        .foregroundStyle(.secondary)
                    Button("再試行") { retryCount += 1 }
                        .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                ProgressView("読み込み中...")
            }
        }
        .task(id: lesson.physicsLesson.id + ":" + String(retryCount)) {
            guard viewModel?.topic.id != lesson.physicsLesson.id else { return }
            loadFailed = false
            do {
                let model = try await ChatViewModel(
                    topic: lesson.physicsLesson,
                    teacher: Teacher(rawValue: selectedTeacher) ?? .friendly,
                    modelContext: modelContext,
                    preferredQuestion: preferredQuestion,
                    pendingStore: .live)
                guard !Task.isCancelled else { return }
                viewModel = model
            } catch {
                guard !Task.isCancelled else { return }
                loadFailed = true
            }
        }
    }
}

struct ChatContentView: View {
    @ObservedObject var viewModel: ChatViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack {
            if let card = viewModel.acquiredCard {
                HStack {
                    Label("カード獲得："+card.name, systemImage: "checkmark.seal.fill")
                    Spacer()
                    Button("閉じる") { viewModel.clearAcquiredCard() }
                }
                .font(.caption)
                .padding(.horizontal)
            }
            if viewModel.isOfflinePractice {
                Label("端末内の練習教材（AI通信なし）", systemImage: "book")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if viewModel.resumedPendingQuestion {
                Label("前回の未回答問題から再開", systemImage: "arrow.counterclockwise")
                    .font(.caption).foregroundStyle(.secondary)
                    .accessibilityIdentifier("practice.resumed")
            }
            ScrollView {
                ScrollViewReader { proxy in
                    VStack(spacing: 12) {
                        ForEach(viewModel.messages) { message in
                            MessageView(message: message, numericRule: message.id == viewModel.messages.last?.id ? viewModel.numericRule : nil) { replyText in
                                viewModel.sendMessage(text: replyText)
                            }
                            .id(message.id)
                        }
                    }
                    .padding()
                    .onChange(of: viewModel.messages) { _ in
                        if let lastMessage = viewModel.messages.last {
                            if reduceMotion {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            } else {
                                withAnimation { proxy.scrollTo(lastMessage.id, anchor: .bottom) }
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
                NavigationLink(destination: NotesView(lesson: viewModel.topic)) {
                    Image(systemName: "book.closed.fill").accessibilityLabel("授業ノート")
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
    var numericRule: NumericPracticeRule? = nil
    @State private var showChoices = false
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
            if let rule = numericRule {
                VStack(alignment: .leading, spacing: 4) {
                    Text("単位 \(rule.unit) で数値を入力して解答できます。").font(.caption)
                    Button(showChoices ? "選択肢を隠す" : "選択肢を見る") { showChoices.toggle() }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("practice.showChoices")
                }
            }
            if let replies = message.suggestedReplies, !replies.isEmpty, numericRule == nil || showChoices {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(replies, id: \.self) { reply in
                        Button(action: { onReplyTapped(reply) }) {
                            Text(reply)
                                .font(.body)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("選択肢: " + reply)
                        .accessibilityIdentifier("practice.answer." + reply)
                    }
                }
                .padding(.vertical, 4)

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
    @FocusState private var inputFocused: Bool

    var body: some View {
        HStack(spacing: 16) {
            TextField(viewModel.numericRule.map { "数値と単位（例：1.5 " + $0.unit + "）" } ?? "メッセージを入力...", text: $inputText, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...5)
                .focused($inputFocused)
                .accessibilityLabel("解答またはメッセージ")
                .accessibilityIdentifier("practice.input")

            Button(action: {
                viewModel.sendMessage(text: inputText)
                inputText = ""
                inputFocused = false
            }) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.largeTitle)
            }
            .accessibilityLabel("送信")
            .accessibilityIdentifier("practice.send")
            .disabled(viewModel.isAITyping || inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding()
        .background(.thinMaterial)
    }
}

struct ChatView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ChatView(lesson: MockData.initialLessons[0])
        }
        .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: true)
    }
}
