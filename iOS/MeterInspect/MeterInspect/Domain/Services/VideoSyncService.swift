import Foundation
import UIKit

struct VideoSyncService: VideoSyncing {
    private let repository: InspectionRepository
    private let videoUploader: InspectionVideoUploading

    init(
        repository: InspectionRepository,
        videoUploader: InspectionVideoUploading
    ) {
        self.repository = repository
        self.videoUploader = videoUploader
    }

    func syncPendingVideos() async throws {

        let inspections = try await repository.fetchAll()

        let pendingInspections = inspections.filter {
            ($0.videoSyncStatus == .pending ||
             $0.videoSyncStatus == .failed) &&
            $0.videoFilePath != nil
        }

        for var inspection in pendingInspections {

            inspection.videoSyncStatus = .uploading
            try await repository.update(inspection)

            do {
                try await videoUploader.uploadVideo(for: inspection)

                inspection.videoSyncStatus = .uploaded
                try await repository.update(inspection)

            } catch {
                inspection.videoSyncStatus = .failed
                try await repository.update(inspection)
            }
        }
    }
}

