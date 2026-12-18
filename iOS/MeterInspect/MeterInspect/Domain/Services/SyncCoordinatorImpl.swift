import Foundation
import UIKit
import Combine

@MainActor
final class SyncCoordinatorImpl: SyncCoordinator {
    private let metadataSyncing: MetadataSyncing
    private let videoSyncing: VideoSyncing
    private let networkMonitor: NetworkMonitor?
    private var errorReporter: SyncErrorReporting? = nil

    private var connectivityCancellable: AnyCancellable?
    private var isSynchronizing = false
    private var needsAnotherPass = false

    init(
        metadataSyncing: MetadataSyncing,
        videoSyncService: VideoSyncing,
        networkMonitor: NetworkMonitor? = nil,
        errorReporter: SyncErrorReporting? = nil
    ) {
        self.metadataSyncing = metadataSyncing
        self.videoSyncing = videoSyncService
        self.networkMonitor = networkMonitor
        self.errorReporter = errorReporter ?? ConsoleSyncErrorReporter()

        observeConnectivity()
    }

    func synchronize() async {
        guard !isSynchronizing else {
            needsAnotherPass = true
            return
        }

        isSynchronizing = true

        repeat {
            needsAnotherPass = false
            async let metadataTask: Void = syncMetadata()
            async let videoTask: Void = syncVideos()

            _ = await (metadataTask, videoTask)

        } while needsAnotherPass

        isSynchronizing = false
    }

    private func syncMetadata() async {
        do {
            try await metadataSyncing.syncPendingMetadata()

        } catch {
            errorReporter?.reportSyncError(
                error: error,
                for: .metadata
            )

        }

    }

    private func syncVideos() async {
        do {
            try await videoSyncing.syncPendingVideos()

        } catch {
            errorReporter?.reportSyncError(
                error: error,
                for: .video
            )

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

