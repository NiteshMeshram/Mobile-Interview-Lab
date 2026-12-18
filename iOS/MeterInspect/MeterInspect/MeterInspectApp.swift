
import SwiftUI
import SwiftData

@main
struct MeterInspectApp: App {

    let appStartupService: AppStartupService
    let inspectionRepository: SwiftDataInspectionRepository
    let sharedModelContainer: ModelContainer
    let syncCoordinator: SyncCoordinator
    let backendHealthChecking: BackendHealthChecking
    let videoStorageService = LocalVideoStorageService()

    init() {
        // 1. Create one shared SwiftData container.
        let container = Self.createModelContainer()
        sharedModelContainer = container

        // 2. Create the shared inspection repository.
        let repository = SwiftDataInspectionRepository(
            modelContext: container.mainContext
        )
        inspectionRepository = repository

        // 3. Configure API dependencies.
        let configuration = APIConfiguration()
        let requestBuilder = RequestBuilder(
            configuration: configuration
        )
        let apiClient = APIClientImpl()

        // 4. Create backend health-check service.
        backendHealthChecking = BackendHealthService(
            configuration: configuration,
            apiClient: apiClient
        )

        // 4. Create metadata API service.
        let metadataUploader = InspectionAPIService(
            apiClient: apiClient,
            requestBuilder: requestBuilder
        )

        // 5. Create metadata synchronization service.
        let metadataSyncService = MetadataSyncService(
            repository: repository,
            metadataUploader: metadataUploader
        )

        // 6. Create startup recovery service.
        let recoveryService = SyncRecoveryService(
            repository: repository
        )

        // 7. Create video API uploader.
        let videoUploader = InspectionVideoAPIService(
            configuration: configuration,
            apiClient: apiClient,
            videoStorageService: videoStorageService
        )

        // 8. Create video synchronization service.
        let videoSyncService = VideoSyncService(
            repository: repository,
            videoUploader: videoUploader
        )

        // 9. Create full sync coordinator.
        let coordinator = SyncCoordinatorImpl(
            metadataSyncing: metadataSyncService,
            videoSyncService: videoSyncService
        )

        syncCoordinator = coordinator

        // 10. Create startup service.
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

    var body: some Scene {
        WindowGroup {
            InspectionListView(
                repository: inspectionRepository,
                customerRepository: SwiftDataCustomerRepository(
                    modelContext: sharedModelContainer.mainContext
                ),
                meterRepository: SwiftDataMeterRepository(
                    modelContext: sharedModelContainer.mainContext
                ),
                syncCoordinator: syncCoordinator,
                backendHealthChecking: backendHealthChecking
            )
            .task {
                await appStartupService.start()
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
