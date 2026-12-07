import Foundation
import UIKit
import Combine

@MainActor
final class SyncCoordinatorImpl: SyncCoordinator {
    private let metadataSyncing: MetadataSyncing
    private let videoSyncing: VideoSyncing
    private let networkMonitor: NetworkMonitor?

    private var connectivityCancellable: AnyCancellable?
    private var isSynchronizing = false


    init(
        metadataSyncing: MetadataSyncing,
        videoSyncService: VideoSyncing,
        networkMonitor: NetworkMonitor? = nil
    ) {
        self.metadataSyncing = metadataSyncing
        self.videoSyncing = videoSyncService
        self.networkMonitor = networkMonitor

        observeConnectivity()
    }

    func synchronize() async {
        guard !isSynchronizing else { return }

        isSynchronizing = true
        defer {
            isSynchronizing = false
        }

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

    private func observeConnectivity() {
        connectivityCancellable = networkMonitor?
            .$isConnected
            .filter { $0 }
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.synchronize()
                }
            }
    }
}

