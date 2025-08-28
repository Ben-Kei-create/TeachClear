import SwiftUI

struct ReviewIntroView: View {
    let lesson: LessonData

    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            Image(systemName: "bell.fill")
                .font(.system(size: 80))
                .foregroundColor(.yellow)
            
            Text("今日はこのレッスンを復習しましょう！")
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
            
            Text(lesson.physicsLesson.title) // Changed from lesson.name
                .font(.largeTitle)
                .fontWeight(.heavy)
                .foregroundColor(.accentColor)
                .multilineTextAlignment(.center)
            
            Text(lesson.physicsLesson.lessonDescription ?? "このレッスンは、あなたの理解度を深めるために重要です。")                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Spacer()
            
            NavigationLink(destination: ChatView(lesson: lesson)) {
                Text("復習を開始する")
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .navigationTitle("復習レッスン")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ReviewIntroView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ReviewIntroView(lesson: MockData.initialLessons[0]) // Changed to initialLessons
        }
    }
}
