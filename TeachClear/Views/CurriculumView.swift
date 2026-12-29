import SwiftUI
import SwiftData

struct CurriculumView: View {
    @StateObject private var viewModel = CurriculumViewModel()

    var body: some View {
        NavigationStack {
            List {
                if viewModel.isLoading {
                    ProgressView("カリキュラムを読み込み中...")
                } else if let errorMessage = viewModel.errorMessage {
                    Text("エラー: \(errorMessage)")
                        .foregroundColor(.red)
                } else {
                    ForEach(viewModel.domains.indices, id: \.self) { domainIndex in
                        let domain = viewModel.domains[domainIndex]
                        let isDomainUnlocked = true // Only first domain is unlocked
                        
                        NavigationLink(destination: UnitListView(domain: domain, isParentUnlocked: isDomainUnlocked)) {
                            HStack {
                                Image(systemName: domain.iconName)
                                    .font(.title2)
                                    .foregroundColor(isDomainUnlocked ? .accentColor : .secondary) // Gray out icon
                                Text(domain.title)
                                    .font(.headline)
                                    .foregroundColor(isDomainUnlocked ? .primary : .secondary) // Gray out text
                            }
                            .padding(.vertical, 4)
                        }
                        .disabled(!isDomainUnlocked) // Disable link
                    }
                }
            }
            .navigationTitle("カリキュラム")
            .onAppear {
                viewModel.loadCurriculum()
            }
        }
    }
}

struct UnitListView: View { // New View for Units
    let domain: PhysicsDomain
    let isParentUnlocked: Bool // Passed from parent

    var body: some View {
        List {
            ForEach(domain.units.indices, id: \.self) { unitIndex in
                let unit = domain.units[unitIndex]
                let isUnitUnlocked = isParentUnlocked // Only first unit in unlocked domain is unlocked
                
                NavigationLink(destination: LessonListView(unit: unit, isParentUnlocked: isUnitUnlocked)) {
                    VStack(alignment: .leading) {
                        Text(unit.title)
                            .font(.headline)
                            .foregroundColor(isUnitUnlocked ? .primary : .secondary) // Gray out text
                    }
                }
                .disabled(!isUnitUnlocked) // Disable link
            }
        }
        .navigationTitle(domain.title)
    }
}

struct LessonListView: View { // New View for Lessons
    @Query private var storedLessons: [LessonData]
    let unit: PhysicsUnit
    let isParentUnlocked: Bool // Passed from parent

    var body: some View {
        List {
            ForEach(unit.lessons) { lesson in // Changed to iterate directly over lessons
                let isLessonUnlocked = isParentUnlocked // Only first lesson in unlocked unit is unlocked
                
                NavigationLink(destination: LessonDetailView(lesson: storedLessons.first { $0.physicsLesson.id == lesson.id } ?? LessonData(id: LessonIdentity.resultID(for: lesson.id), name: lesson.title, progress: 0.0, isCompleted: false, physicsLesson: lesson, lastStudied: nil, reviewLevel: 0, nextReviewDate: nil))) {
                    VStack(alignment: .leading) {
                        Text(lesson.title)
                            .font(.headline)
                            .foregroundColor(isLessonUnlocked ? .primary : .secondary) // Gray out text
                        if let description = lesson.lessonDescription {
                            Text(description)
                                .font(.subheadline)
                                .foregroundColor(isLessonUnlocked ? .secondary : Color.secondary.opacity(0.5)) // Gray out description
                        }
                    }
                }
                .disabled(!isLessonUnlocked) // Disable link
            }
        }
        .navigationTitle(unit.title)
    }
}

struct CurriculumView_Previews: PreviewProvider {
    static var previews: some View {
        CurriculumView()
    }
}