import Foundation

@MainActor
final class AppStartupService {

    private let syncRecoveryService: SyncRecoveryService
    private let syncCoordinator: SyncCoordinator

    init(
        syncRecoveryService: SyncRecoveryService,
        syncCoordinator: SyncCoordinator
    ) {
        self.syncRecoveryService = syncRecoveryService
        self.syncCoordinator = syncCoordinator
    }

    func start() async {
        do {
            try await syncRecoveryService.recoverInterruptedSyncs()
            await syncCoordinator.synchronize()
        } catch {
            print("[Startup Error] \(error.localizedDescription)")
        }
    }
}

