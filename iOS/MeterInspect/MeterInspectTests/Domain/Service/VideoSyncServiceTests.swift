import Foundation
import Testing
@testable import MeterInspect

@MainActor
struct VideoSyncServiceTests {

    @Test
    func syncPendingVideos_noPendingVideos_doesNotUpload() async throws {

        // Given
        let inspection = makeInspection(
            videoStatus: .uploaded,
            videoFilePath: "/tmp/meter-video.mp4"
        )

        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let uploader = MockVideoUploader()

        let sut = VideoSyncService(
            repository: repository,
            videoUploader: uploader
        )

        // When
        try await sut.syncPendingVideos()

        // Then
        #expect(uploader.uploadedIDs.isEmpty)
    }

    @Test
    func syncPendingVideos_successfulUpload_updatesStatusToUploaded() async throws {

        // Given
        let inspection = makeInspection(
            videoStatus: .pending,
            videoFilePath: "/tmp/meter-video.mp4"
        )

        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let uploader = MockVideoUploader()

        let sut = VideoSyncService(
            repository: repository,
            videoUploader: uploader
        )

        // When
        try await sut.syncPendingVideos()

        // Then
        let updatedInspection = try #require(
            repository.inspections.first
        )

        #expect(updatedInspection.videoSyncStatus == .uploaded)
        #expect(uploader.uploadedIDs == [inspection.id])
    }


    @Test
    func syncPendingVideos_failedUpload_updatesStatusToFailed() async throws {

        // Given
        let inspection = makeInspection(
            videoStatus: .pending,
            videoFilePath: "/tmp/meter-video.mp4"
        )

        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let uploader = MockVideoUploader(
            failingIDs: [inspection.id]
        )

        let sut = VideoSyncService(
            repository: repository,
            videoUploader: uploader
        )

        // When
        try await sut.syncPendingVideos()

        // Then
        let updatedInspection = try #require(
            repository.inspections.first
        )

        #expect(updatedInspection.videoSyncStatus == .failed)
        #expect(uploader.uploadedIDs == [inspection.id])
    }

    @Test
    func syncPendingVideos_failedVideo_canBeRetried() async throws {

        // Given
        let inspection = makeInspection(
            videoStatus: .failed,
            videoFilePath: "/tmp/meter-video.mp4"
        )

        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let uploader = MockVideoUploader()
        let sut = VideoSyncService(
            repository: repository,
            videoUploader: uploader
        )

        // When
        try await sut.syncPendingVideos()

        // Then
        let updatedInspection = try #require(
            repository.inspections.first
        )

        #expect(updatedInspection.videoSyncStatus == .uploaded)
        #expect(uploader.uploadedIDs == [inspection.id])
    }

    @Test
    func syncPendingVideos_multipleVideos_uploadsAllPendingVideos() async throws {

        // Given
        let firstInspection = makeInspection(
            videoStatus: .pending,
            videoFilePath: "/tmp/video-1.mp4"
        )

        let secondInspection = makeInspection(
            videoStatus: .pending,
            videoFilePath: "/tmp/video-2.mp4"
        )

        let repository = MockInspectionRepository()
        repository.seed([firstInspection, secondInspection])

        let uploader = MockVideoUploader()

        let sut = VideoSyncService(
            repository: repository,
            videoUploader: uploader
        )

        // When
        try await sut.syncPendingVideos()

        // Then
        #expect(repository.inspections.allSatisfy {
            $0.videoSyncStatus == .uploaded
        })

        #expect(uploader.uploadedIDs.count == 2)
        #expect(Set(uploader.uploadedIDs) == Set([
            firstInspection.id,
            secondInspection.id
        ]))
    }

    @Test
    func syncPendingVideos_failedVideo_doesNotBlockOtherVideos() async throws {

        // Given
        let failedInspection = makeInspection(
            videoStatus: .pending,
            videoFilePath: "/tmp/video-1.mp4"
        )

        let successfulInspection = makeInspection(
            videoStatus: .pending,
            videoFilePath: "/tmp/video-2.mp4"
        )

        let repository = MockInspectionRepository()
        repository.seed([failedInspection, successfulInspection])

        let uploader = MockVideoUploader(
            failingIDs: [failedInspection.id]
        )

        let sut = VideoSyncService(
            repository: repository,
            videoUploader: uploader
        )

        // When
        try await sut.syncPendingVideos()

        // Then
        let failedResult = try #require(
            repository.inspections.first {
                $0.id == failedInspection.id
            }
        )

        let successfulResult = try #require(
            repository.inspections.first {
                $0.id == successfulInspection.id
            }
        )

        #expect(failedResult.videoSyncStatus == .failed)
        #expect(successfulResult.videoSyncStatus == .uploaded)
        #expect(uploader.uploadedIDs.count == 2)
    }

    @Test
    func syncPendingVideos_withoutVideoFilePath_doesNotUpload() async throws {

        // Given
        let inspection = makeInspection(
            videoStatus: .pending,
            videoFilePath: nil
        )

        let repository = MockInspectionRepository()
        repository.seed([inspection])

        let uploader = MockVideoUploader()

        let sut = VideoSyncService(
            repository: repository,
            videoUploader: uploader
        )

        // When
        try await sut.syncPendingVideos()

        // Then
        let updatedInspection = try #require(
            repository.inspections.first
        )

        #expect(updatedInspection.videoSyncStatus == .pending)
        #expect(uploader.uploadedIDs.isEmpty)
    }


    private func makeInspection(
        videoStatus: VideoSyncStatus,
        videoFilePath: String?
    ) -> Inspection {

        var inspection = Inspection(
            id: UUID(),
            meterID: UUID(),
            readings: 1250.50,
            inspectionDate: Date(),
            videoFilePath: videoFilePath,
            status: .draft
        )

        inspection.videoSyncStatus = videoStatus
        return inspection
    }
}

@MainActor
private final class MockVideoUploader: InspectionVideoUploading {

    private let failingIDs: Set<UUID>
    private(set) var uploadedIDs: [UUID] = []

    init(failingIDs: Set<UUID> = []) {
        self.failingIDs = failingIDs
    }

    func uploadVideo(for inspection: Inspection) async throws {
        uploadedIDs.append(inspection.id)

        if failingIDs.contains(inspection.id) {
            throw MockVideoUploadError.uploadFailed
        }
    }
}

private enum MockVideoUploadError: Error {
    case uploadFailed
}

