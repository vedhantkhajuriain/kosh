import SwiftUI
import SwiftData

@main
struct KoshApp: App {
    let container: ModelContainer

    init() {
        do {
            let schema = Schema([
                BudgetBucket.self,
                TransactionRecord.self,
                AppSettings.self
            ])
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootContainerView(modelContext: container.mainContext)
        }
        .modelContainer(container)
    }
}

private struct RootContainerView: View {
    @State private var store: KoshStore

    init(modelContext: ModelContext) {
        _store = State(initialValue: KoshStore(modelContext: modelContext))
    }

    var body: some View {
        DashboardView()
            .environment(store)
            .preferredColorScheme(store.settings?.isDarkMode == true ? .dark : .light)
            .onAppear {
                store.checkAndRunCycleResetIfNeeded()
            }
    }
}
