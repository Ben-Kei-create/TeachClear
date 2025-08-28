import SwiftUI

struct LessonDetailView: View {
    let lesson: LessonData
    var onCompleteReview: (() -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                Text(lesson.physicsLesson.title) // Changed from lesson.name
                    .font(.largeTitle)
                    .fontWeight(.bold)

                // Progress Section
                VStack(alignment: .leading) {
                    ProgressView(value: lesson.progress)
                        .progressViewStyle(LinearProgressViewStyle(tint: .accentColor))
                    Text(String(format: "進捗: %.0f%%", lesson.progress * 100))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Description
                // Fixed: Use lessonDescription instead of description
                if let description = lesson.physicsLesson.lessonDescription {
                    Text(description)
                        .font(.body)
                }
                
                Spacer(minLength: 20)

                // Action Buttons
                // This should navigate to the ChatView
                NavigationLink(destination: ChatView(lesson: lesson)) {
                    Text("レッスンを開始")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }

                HStack {
                    if let onCompleteReview = onCompleteReview {
                        Button(action: onCompleteReview) {
                            Label("復習を完了", systemImage: "checkmark.circle")
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    Spacer()

                    Button(action: {
                        // Share action
                    }) {
                        Label("シェア", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.top)

            }
            .padding()
        }
        .navigationTitle(lesson.physicsLesson.title) // Changed from lesson.name
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LessonDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            LessonDetailView(lesson: MockData.initialLessons[0], onCompleteReview: {
                print("Review completed!")
            })
        }
    }
}
