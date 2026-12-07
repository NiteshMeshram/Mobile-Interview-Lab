import Foundation
import Testing
@testable import MeterInspect

@MainActor
struct SyncRecoveryServiceTests {

    // MARK: - Test Helper

    private func makeInspection(
        metadataStatus: MetadataSyncStatus = .pending,
        videoStatus: VideoSyncStatus = .notRequired
    ) -> Inspection {
        Inspection(
            id: UUID(),
            meterID: UUID(),
            readings: Decimal(123),
            inspectionDate: Date(),
            videoFilePath: "/tmp/meter.mp4",
            status: .draft,
            metadataSyncStatus: metadataStatus,
            videoSyncStatus: videoStatus
        )
    }

    // MARK: - Tests

    @Test
    func recoverInterruptedSyncs_syncingMetadata_resetsToPending() async throws {
        // Given
        let inspection = makeInspection(metadataStatus: .syncing)
        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let sut = SyncRecoveryService(repository: repository)

        // When
        try await sut.recoverInterruptedSyncs()

        // Then
        let recovered = try await repository.fetch(by: inspection.id)
        #expect(recovered?.metadataSyncStatus == .pending)
    }

    @Test
    func recoverInterruptedSyncs_uploadingVideo_resetsToPending() async throws {
        // Given
        let inspection = makeInspection(videoStatus: .uploading)
        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let sut = SyncRecoveryService(repository: repository)

        // When
        try await sut.recoverInterruptedSyncs()

        // Then
        let recovered = try await repository.fetch(by: inspection.id)
        #expect(recovered?.videoSyncStatus == .pending)
    }

    @Test
    func recoverInterruptedSyncs_bothOperationsInterrupted_resetsBothStatuses() async throws {
        // Given
        let inspection = makeInspection(
            metadataStatus: .syncing,
            videoStatus: .uploading
        )
        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let sut = SyncRecoveryService(repository: repository)

        // When
        try await sut.recoverInterruptedSyncs()

        // Then
        let recovered = try await repository.fetch(by: inspection.id)

        #expect(recovered?.metadataSyncStatus == .pending)
        #expect(recovered?.videoSyncStatus == .pending)
    }

    @Test
    func recoverInterruptedSyncs_failedAndCompletedStatuses_remainUnchanged() async throws {
        // Given
        let inspection = makeInspection(
            metadataStatus: .failed,
            videoStatus: .uploaded
        )
        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let sut = SyncRecoveryService(repository: repository)

        // When
        try await sut.recoverInterruptedSyncs()

        // Then
        let recovered = try await repository.fetch(by: inspection.id)

        #expect(recovered?.metadataSyncStatus == .failed)
        #expect(recovered?.videoSyncStatus == .uploaded)
    }

    @Test
    func recoverInterruptedSyncs_fetchFailure_propagatesError() async {
        // Given
        let repository = MockInspectionRepository()
        repository.shouldThrowOnFetchAll = true

        let sut = SyncRecoveryService(repository: repository)

        // When / Then
        do {
            try await sut.recoverInterruptedSyncs()
            Issue.record("Expected repository fetch failure")
        } catch {
            #expect(error is MockRepositoryError)
        }
    }
}

