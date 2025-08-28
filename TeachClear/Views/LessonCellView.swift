import SwiftUI

struct LessonCellView: View {
    let lesson: LessonData

    private var statusIcon: (name: String, color: Color) {
        if lesson.isCompleted {
            return ("checkmark.circle.fill", .green)
        }
        
        if let nextReviewDate = lesson.nextReviewDate,
           Calendar.current.isDateInToday(nextReviewDate) {
            return ("bell.fill", .yellow)
        }
        
        if lesson.progress > 0 {
            return ("clock.fill", .gray)
        }
        
        return ("book.closed.fill", .accentColor)
    }

    var body: some View {
        HStack(spacing: 16) {
            // Left: Icon
            Image(systemName: statusIcon.name)
                .font(.largeTitle)
                .foregroundColor(statusIcon.color)
                .frame(width: 44)

            // Center: Title and Progress
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.name)
                    .font(.headline)
                    .lineLimit(1)
                
                // Fixed: Use lessonDescription instead of description
                if let description = lesson.physicsLesson.lessonDescription, !description.isEmpty {
                     Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                ProgressView(value: lesson.progress)
            }

            // Right: Percentage
            Text(String(format: "%.0f%%", lesson.progress * 100))
                .font(.title3)
                .fontWeight(.bold)
                .frame(width: 60, alignment: .trailing)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(lesson.name), 進捗 \(Int(lesson.progress * 100))%")
        .accessibilityHint("タップで詳細へ")
    }
}

// プレビュー用にサンプルデータを作成
struct LessonCellView_Previews: PreviewProvider {
    static var sampleLessons: [LessonData] {
        [
            LessonData(
                id: UUID(),
                name: "力のつり合い",
                progress: 1.0,
                isCompleted: true,
                // Fixed: Use lessonDescription parameter name
                physicsLesson: PhysicsLesson(id: "f1", title: "力のつり合い", lessonDescription: "物体にかかる力のバランスについて学びます", initialPrompt: "力のつり合いについて学びましょう"),
                lastStudied: Date(),
                reviewLevel: 0,
                nextReviewDate: Date()
            ),
            LessonData(
                id: UUID(),
                name: "運動の法則",
                progress: 0.6,
                isCompleted: false,
                // Fixed: Use lessonDescription parameter name
                physicsLesson: PhysicsLesson(id: "f2", title: "運動の法則", lessonDescription: "ニュートンの運動法則について学びます", initialPrompt: "運動の法則について学びましょう"),
                lastStudied: nil,
                reviewLevel: 0,
                nextReviewDate: nil
            )
        ]
    }
    
    static var previews: some View {
        VStack {
            ForEach(sampleLessons) { lesson in
                LessonCellView(lesson: lesson)
            }
        }
        .padding()
    }
}
