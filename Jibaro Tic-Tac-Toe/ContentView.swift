import SwiftUI

struct ContentView: View {
    var body: some View {
        MenuView()
            .onAppear {
                ConsentManager.shared.startIfNeeded()
            }
    }
}

#Preview {
    ContentView()
}