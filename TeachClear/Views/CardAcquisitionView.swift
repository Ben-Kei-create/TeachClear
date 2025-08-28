
import SwiftUI
import SwiftData // Import SwiftData

struct CardAcquisitionView: View {
    let acquiredCard: Card
    @Binding var isShowing: Bool
    
    @State private var showDetails = false
    @State private var scale: CGFloat = 0.1
    @State private var opacity: Double = 0.0

    // Inject ModelContext
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ZStack {
            // Background Dimmer
            Color.black.opacity(0.7)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture {
                    withAnimation {
                        isShowing = false
                    }
                }

            VStack {
                Spacer()
                
                Text("新しいカードをゲット！")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .scaleEffect(scale)
                    .opacity(opacity)
                    .onAppear {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.5, blendDuration: 0)) {
                            scale = 1.0
                            opacity = 1.0
                        }
                    }
                
                Spacer()

                CardView(card: acquiredCard) // Reusing the CardView
                    .scaleEffect(scale)
                    .opacity(opacity)
                    .onTapGesture {
                        withAnimation {
                            showDetails.toggle()
                        }
                    }
                
                if showDetails {
                    Text(acquiredCard.cardDescription)
                        .font(.body)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding()
                        .transition(.opacity.animation(.easeIn(duration: 0.5).delay(0.5)))
                }
                
                Spacer()
                
                Button("閉じる") {
                    withAnimation {
                        isShowing = false
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.white)
                .foregroundColor(.black)
                .padding(.bottom, 50)
            }
        }
    }
}

struct CardAcquisitionView_Previews: PreviewProvider {
    static var previews: some View {
        // Need to provide a ModelContext for the preview
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        do {
            let container = try ModelContainer(for: Card.self, configurations: config)
            return CardAcquisitionView(acquiredCard: CardService(modelContext: container.mainContext).allCards[0], isShowing: .constant(true))
                .modelContainer(container) // Provide ModelContext to the preview
        } catch {
            fatalError("Failed to create ModelContainer for preview: \(error)")
        }
    }
}
