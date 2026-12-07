import Foundation

/// Fetches pending or failed inspections and synchronizes their metadata with the backend.

@MainActor
final class MetadataSyncService: MetadataSyncing {
    private let repository: InspectionRepository
    private let metadataUploader: InspectionMetadataUploading

    init(
        repository: InspectionRepository,
        metadataUploader: InspectionMetadataUploading
    ) {
        self.repository = repository
        self.metadataUploader = metadataUploader
    }

    func syncPendingMetadata() async throws {
        let inspections = try await repository.fetchAll()

        let pendingInspections = inspections.filter {
            $0.metadataSyncStatus == .pending ||
            $0.metadataSyncStatus == .failed
        }

        for var inspection in pendingInspections {
            inspection.metadataSyncStatus = .syncing

            try await repository.update(inspection)

            do {
                try await metadataUploader.uploadMetadata(for: inspection)

                inspection.metadataSyncStatus = .synced
                try await repository.update(inspection)

            } catch {
                inspection.metadataSyncStatus = .failed
                try await repository.update(inspection)
            }
        }
    }
}

