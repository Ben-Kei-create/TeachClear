
import SwiftUI
import SwiftData // Import SwiftData

struct CardCollectionView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedCardType: CardType = .formula
    @State private var viewModel: CardCollectionViewModel?
    
    var body: some View {
        VStack {
            if let viewModel = viewModel {
                Picker("カードタイプ", selection: $selectedCardType) {
                    ForEach(CardType.allCases, id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                        ForEach(viewModel.cards(ofType: selectedCardType)) { card in
                            CardView(card: card)
                        }
                    }
                    .padding()
                }
            } else {
                ProgressView("読み込み中...")
            }
        }
        .navigationTitle("カードコレクション")
        .onAppear {
            if viewModel == nil {
                viewModel = CardCollectionViewModel(modelContext: modelContext)
            }
        }
    }
}

struct CardView: View { // Updated CardView struct
    let card: Card // Changed from RewardCard
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white)
                .shadow(radius: 4)
            
            VStack {
                Spacer()
                if let imageName = card.imageName {
                    Image(systemName: imageName) // Use systemName for SF Symbols
                        .resizable()
                        .scaledToFit()
                        .frame(height: 120)
                } else if let formula = card.formulaText {
                    Text(formula)
                        .font(.system(size: 32, weight: .bold))
                        .multilineTextAlignment(.center)
                        .padding()
                }
                Spacer()
                Text(card.cardDescription)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 8)
            }
            
            Circle()
                .fill(colorForType(card.type))
                .frame(width: 20, height: 20)
                .padding(8)
        }
        .frame(width: 150, height: 220)
    }
    
    func colorForType(_ type: CardType) -> Color {
        switch type {
        case .formula: return .blue
        case .character: return .red
        case .event: return .green
        case .element: return .yellow
        }
    }
}

struct CardCollectionView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            CardCollectionView()
        }
    }
}
