import Foundation

@MainActor
final class SyncRecoveryService {

    private let repository: InspectionRepository

    init(repository: InspectionRepository) {
        self.repository = repository
    }

    func recoverInterruptedSyncs() async throws {
        let inspections = try await repository.fetchAll()

        for var inspection in inspections {
            var needsUpdate = false

            if inspection.metadataSyncStatus == .syncing {
                inspection.metadataSyncStatus = .pending
                needsUpdate = true
            }

            if inspection.videoSyncStatus == .uploading {
                inspection.videoSyncStatus = .pending
                needsUpdate = true
            }

            if needsUpdate {
                try await repository.update(inspection)
            }
        }
    }
}

