import SwiftUI

// Tab definition
enum Tab: String, CaseIterable {
    case home
    case cards // New tab
    case progress
    case settings

    var title: String {
        switch self {
        case .home: return "ホーム"
        case .cards: return "カード" // New title
        case .progress: return "進捗"
        case .settings: return "設定"
        }
    }

    var iconName: String {
        switch self {
        case .home: return "house.fill"
        case .cards: return "rectangle.stack.fill" // New icon
        case .progress: return "chart.bar.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ContentView: View {
    @State private var selectedTab: Tab = .home
    
    // This is to hide the original TabView
    init() {
        UITabBar.appearance().isHidden = true
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tab Content
                TabView(selection: $selectedTab) {
                    HomeView()
                        .tag(Tab.home)

                    CardCollectionView() // New tab content
                        .tag(Tab.cards)

                    ProgressSummaryView()
                        .tag(Tab.progress)

                    SettingsView()
                        .tag(Tab.settings)
                }

                // Custom Tab Bar
                CustomTabBar(selectedTab: $selectedTab)
            }
            .navigationTitle(selectedTab.title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct CustomTabBar: View {
    @Binding var selectedTab: Tab

    var body: some View {
        HStack {
            ForEach(Tab.allCases, id: \.self) { tab in
                Spacer()
                Button {
                    selectedTab = tab
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.iconName)
                            .font(.system(size: 22, weight: .bold))
                        Text(tab.title)
                            .font(.system(size: 10))
                    }
                    .foregroundColor(selectedTab == tab ? .accentColor : .gray)
                }
                .accessibilityIdentifier("tab." + tab.rawValue)
                .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
                Spacer()
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 16)
        .background(.thinMaterial)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(SettingsViewModel())
    }
}