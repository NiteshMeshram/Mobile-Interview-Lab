import Foundation
import Testing
@testable import MeterInspect

@MainActor
struct MetadataSyncServiceTests {

    // MARK: - Tests

    @Test
    func syncPendingMetadata_noPendingInspections_doesNotUpload() async throws {
        let inspection = makeInspection(metadataStatus: .synced)
        let repository = MockInspectionRepository()
repository.seed([inspection])
        let uploader = MockMetadataUploader()

        let sut = makeSUT(repository: repository, uploader: uploader)

        try await sut.syncPendingMetadata()

        #expect(uploader.uploadedIDs.isEmpty)
    }

    @Test
    func syncPendingMetadata_successfulUpload_updatesStatusToSynced() async throws {
        let inspection = makeInspection(metadataStatus: .pending)
        let repository = MockInspectionRepository()
repository.seed([inspection])
        let uploader = MockMetadataUploader()

        let sut = makeSUT(repository: repository, uploader: uploader)

        try await sut.syncPendingMetadata()

        let updatedInspection = try #require(
            repository.inspections.first
        )

        #expect(updatedInspection.metadataSyncStatus == .synced)
        #expect(uploader.uploadedIDs == [inspection.id])
    }

    @Test
    func syncPendingMetadata_failedUpload_updatesStatusToFailed() async throws {
        let inspection = makeInspection(metadataStatus: .pending)
        let repository = MockInspectionRepository()
repository.seed([inspection])
        let uploader = MockMetadataUploader(
            failingIDs: [inspection.id]
        )

        let sut = makeSUT(repository: repository, uploader: uploader)

        try await sut.syncPendingMetadata()

        let updatedInspection = try #require(
            repository.inspections.first
        )

        #expect(updatedInspection.metadataSyncStatus == .failed)
        #expect(uploader.uploadedIDs == [inspection.id])
    }

    @Test
    func syncPendingMetadata_oneUploadFails_continuesWithOtherInspections() async throws {
        let firstInspection = makeInspection(metadataStatus: .pending)
        let secondInspection = makeInspection(metadataStatus: .pending)

        let repository = MockInspectionRepository()
        repository.seed([firstInspection, secondInspection])

        let uploader = MockMetadataUploader(
            failingIDs: [firstInspection.id]
        )

        let sut = makeSUT(repository: repository, uploader: uploader)

        try await sut.syncPendingMetadata()

        let firstUpdated = try #require(
            repository.inspections.first { $0.id == firstInspection.id }
        )

        let secondUpdated = try #require(
            repository.inspections.first { $0.id == secondInspection.id }
        )

        #expect(firstUpdated.metadataSyncStatus == .failed)
        #expect(secondUpdated.metadataSyncStatus == .synced)
        #expect(uploader.uploadedIDs.count == 2)
    }

    @Test
    func syncPendingMetadata_failedInspection_retriesUpload() async throws {
        let inspection = makeInspection(metadataStatus: .failed)
        let repository = MockInspectionRepository()
repository.seed([inspection])
        let uploader = MockMetadataUploader()

        let sut = makeSUT(repository: repository, uploader: uploader)

        try await sut.syncPendingMetadata()

        let updatedInspection = try #require(
            repository.inspections.first
        )

        #expect(updatedInspection.metadataSyncStatus == .synced)
        #expect(uploader.uploadedIDs == [inspection.id])
    }

    // MARK: - Helpers

    private func makeSUT(
        repository: MockInspectionRepository,
        uploader: MockMetadataUploader
    ) -> MetadataSyncService {
        MetadataSyncService(
            repository: repository,
            metadataUploader: uploader
        )
    }

    private func makeInspection(
        metadataStatus: MetadataSyncStatus
    ) -> Inspection {
        var inspection = Inspection(
            id: UUID(),
            meterID: UUID(),
            readings: 1250.50,
            inspectionDate: Date(),
            videoFilePath: nil,
            status: .draft
        )

        inspection.metadataSyncStatus = metadataStatus
        return inspection
    }
}

@MainActor
private final class MockMetadataUploader: InspectionMetadataUploading {

    private let failingIDs: Set<UUID>
    private(set) var uploadedIDs: [UUID] = []

    init(failingIDs: Set<UUID> = []) {
        self.failingIDs = failingIDs
    }

    func uploadMetadata(for inspection: Inspection) async throws {
        uploadedIDs.append(inspection.id)

        if failingIDs.contains(inspection.id) {
            throw MockError.uploadFailed
        }
    }
}

private enum MockError: Error {
    case uploadFailed
}
