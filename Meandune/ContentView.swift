import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Meandune ist eine App.")
            .font(.title)
            .multilineTextAlignment(.center)
            .padding()
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
