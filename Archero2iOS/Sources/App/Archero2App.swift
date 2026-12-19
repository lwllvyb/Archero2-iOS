import SwiftUI

@main
struct Archero2App: App {
    @StateObject private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
