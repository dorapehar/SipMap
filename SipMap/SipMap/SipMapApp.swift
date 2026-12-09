import SwiftUI
import SwiftData

@main
struct SipMapApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Cafe.self, Visit.self, VisitPhoto.self])
    }
}
