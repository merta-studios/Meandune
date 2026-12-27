import SwiftUI

struct ContentView: View {
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
            ToolbarView()
            FloatingWindowHost()
            PencilHoverOverlay()
        }
        .font(AppTypography.font())
        .ignoresSafeArea()
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
