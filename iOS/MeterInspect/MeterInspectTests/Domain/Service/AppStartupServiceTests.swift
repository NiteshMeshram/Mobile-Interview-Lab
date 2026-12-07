import Foundation
import Testing
@testable import MeterInspect

@MainActor
struct AppStartupServiceTests {

    // MARK: - Mock

    final class MockSyncCoordinator: SyncCoordinator {

        private(set) var synchronizeCallCount = 0

        func synchronize() async {
            synchronizeCallCount += 1
        }
    }

    // MARK: - Tests

    @Test
    func start_successfulRecovery_triggersSynchronization() async {
        // Given
        let repository = MockInspectionRepository()
        let recoveryService = SyncRecoveryService(
            repository: repository
        )
        let coordinator = MockSyncCoordinator()

        let sut = AppStartupService(
            syncRecoveryService: recoveryService,
            syncCoordinator: coordinator
        )

        // When
        await sut.start()

        // Then
        #expect(coordinator.synchronizeCallCount == 1)
    }

    @Test
    func start_recoveryFailure_doesNotTriggerSynchronization() async {
        // Given
        let repository = MockInspectionRepository()
        repository.shouldThrowOnFetchAll = true

        let recoveryService = SyncRecoveryService(
            repository: repository
        )
        let coordinator = MockSyncCoordinator()

        let sut = AppStartupService(
            syncRecoveryService: recoveryService,
            syncCoordinator: coordinator
        )

        // When
        await sut.start()

        // Then
        #expect(coordinator.synchronizeCallCount == 0)
    }
}

