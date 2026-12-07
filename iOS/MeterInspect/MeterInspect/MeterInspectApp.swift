import SwiftUI
import SwiftData

@main
struct MeterInspectApp: App {

    let appStartupService: AppStartupService
    let inspectionRepository: SwiftDataInspectionRepository
    let apiClient = APIClientImpl()

    init() {

        // 1. Create SwiftData container
        let container = Self.createModelContainer()
        sharedModelContainer = container

        // 2. Create one shared inspection repository
        let repository = SwiftDataInspectionRepository(
            modelContext: container.mainContext
        )
        inspectionRepository = repository

        // 3. Create startup recovery service
        let recoveryService = SyncRecoveryService(
            repository: repository
        )

        // 4. Synchronization will be connected when
        // backend and video uploader implementations are ready.
        let syncCoordinator = DeferredSyncCoordinator()

        // 5. Create startup service
        appStartupService = AppStartupService(
            syncRecoveryService: recoveryService,
            syncCoordinator: syncCoordinator
        )
    }

    private static func createModelContainer() -> ModelContainer {

        let schema = Schema([
            InspectionEntity.self,
            CustomerEntity.self,
            MeterEntity.self
        ])

        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            let container = try ModelContainer(
                for: schema,
                configurations: [configuration]
            )

            try SampleDataSeeder.seedIfNeeded(
                context: container.mainContext
            )

            return container

        } catch {
            fatalError(
                "Failed to initialize SwiftData container: \(error)"
            )
        }
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            InspectionEntity.self,
            CustomerEntity.self,
            MeterEntity.self
        ])

        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            let container = try ModelContainer(
                for: schema,
                configurations: [configuration]
            )

            try SampleDataSeeder.seedIfNeeded(
                context: container.mainContext
            )

            return container

        } catch {
            fatalError("Failed to initialize SwiftData container: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            InspectionListView(
                repository: SwiftDataInspectionRepository(
                    modelContext: sharedModelContainer.mainContext
                ),
                customerRepository: SwiftDataCustomerRepository(
                    modelContext: sharedModelContainer.mainContext
                ),
                meterRepository: SwiftDataMeterRepository(
                    modelContext: sharedModelContainer.mainContext
                )
            )
            .task {
                await appStartupService.start()
            }
        }
        .modelContainer(sharedModelContainer)
    }
}

// Temporary coordinator until backend integration is ready.
@MainActor
private final class DeferredSyncCoordinator: SyncCoordinator {

    func synchronize() async {
        // Intentionally deferred.
    }
}
