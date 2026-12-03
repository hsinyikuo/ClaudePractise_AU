import SwiftUI
import SwiftData

@main
struct AusTripApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
            .modelContainer(for: [TripDay.self, Expense.self])
    }
}
