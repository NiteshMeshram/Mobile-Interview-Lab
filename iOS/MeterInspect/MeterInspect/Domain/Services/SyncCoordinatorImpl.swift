import Foundation
import UIKit

@MainActor
final class SyncCoordinatorImpl: SyncCoordinator {
    private let metadataSyncing: MetadataSyncing
    private let videoSyncing: VideoSyncing

    init(
        metadataSyncing: MetadataSyncing,
        videoSyncService: VideoSyncing
    ) {
        self.metadataSyncing = metadataSyncing
        self.videoSyncing = videoSyncService
    }

    func synchronize() async {
        async let metadataTask: Void = syncMetadata()
        async let videoTask: Void = syncVideos()

        _ = await (metadataTask, videoTask)
    }

    private func syncMetadata() async {
        do {
            try await metadataSyncing.syncPendingMetadata()

        } catch {
            // TODO: Add metadata sync error reporting.

        }

    }

    private func syncVideos() async {
        do {
            try await videoSyncing.syncPendingVideos()

        } catch {
            // TODO: Add video sync error reporting.

        }

    }


}

