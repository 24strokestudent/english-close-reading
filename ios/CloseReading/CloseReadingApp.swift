import SwiftUI

@main
struct CloseReadingApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .tint(Palette.primary)
                .preferredColorScheme(.light)
        }
    }
}
