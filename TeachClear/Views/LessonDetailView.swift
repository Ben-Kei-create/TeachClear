import SwiftUI

struct LessonDetailView: View {
    let lesson: LessonData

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

                Text("正解した初回学習と予定された復習で進捗が上がります。繰り返し解いても、復習日より前には進捗は増えません。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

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
            LessonDetailView(lesson: MockData.initialLessons[0])
        }
    }
}
