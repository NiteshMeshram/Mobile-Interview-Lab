import Foundation
import Testing
@testable import MeterInspect

@MainActor
struct SyncCoordinatorImplTests {

    var concurrencyTracker: SyncConcurrencyTracker?
    // MARK: - Mocks

    final class MockMetadataSyncing: MetadataSyncing {

        var shouldFail = false
        private(set) var syncCallCount = 0

        var suspensionGate: SyncSuspensionGate?
        var concurrencyTracker: SyncConcurrencyTracker?

        func syncPendingMetadata() async throws {
            syncCallCount += 1

            await suspensionGate?.pause()
            await concurrencyTracker?.taskStarted()

            do {
                try await Task.sleep(for: .milliseconds(200))

                if shouldFail {
                    throw SyncTestError.failed
                }

                await concurrencyTracker?.taskFinished()
            } catch {
                await concurrencyTracker?.taskFinished()
                throw error
            }
        }
    }

    final class MockVideoSyncing: VideoSyncing {

        var shouldFail = false
        private(set) var syncCallCount = 0
        var concurrencyTracker: SyncConcurrencyTracker?

        func syncPendingVideos() async throws {
            syncCallCount += 1

            await concurrencyTracker?.taskStarted()

            do {
                try await Task.sleep(for: .milliseconds(200))

                if shouldFail {
                    throw SyncTestError.failed
                }

                await concurrencyTracker?.taskFinished()
            } catch {
                await concurrencyTracker?.taskFinished()
                throw error
            }
        }
    }

    enum SyncTestError: Error {
        case failed
    }

    // MARK: - Test Helpers

    private func makeSUT(
        metadataSyncing: MockMetadataSyncing? = nil,
        videoSyncing: MockVideoSyncing? = nil,
        networkMonitor: NetworkMonitor? = nil,
        errorReporter: MockSyncErrorReporter? = nil
    ) -> (
        sut: SyncCoordinatorImpl,
        metadataSyncing: MockMetadataSyncing,
        videoSyncing: MockVideoSyncing
    ) {
        let metadataSyncing = metadataSyncing ?? MockMetadataSyncing()
        let videoSyncing = videoSyncing ?? MockVideoSyncing()

        let sut = SyncCoordinatorImpl(
            metadataSyncing: metadataSyncing,
            videoSyncService: videoSyncing,
            networkMonitor: networkMonitor,
            errorReporter: errorReporter
        )

        return (sut, metadataSyncing, videoSyncing)
    }

    actor SyncSuspensionGate {

        private var hasStarted = false

        private var startContinuation:
        CheckedContinuation<Void, Never>?

        private var releaseContinuation:
        CheckedContinuation<Void, Never>?

        func pause() async {
            hasStarted = true

            startContinuation?.resume()
            startContinuation = nil

            await withCheckedContinuation { continuation in
                releaseContinuation = continuation
            }
        }

        func waitUntilStarted() async {
            guard !hasStarted else { return }

            await withCheckedContinuation { continuation in
                startContinuation = continuation
            }
        }

        func release() {
            releaseContinuation?.resume()
            releaseContinuation = nil
        }
    }

    @Test
    func synchronize_callsBothSyncServices() async {
        // Given
        let context = makeSUT()

        // When
        await context.sut.synchronize()

        // Then
        #expect(context.metadataSyncing.syncCallCount == 1)
        #expect(context.videoSyncing.syncCallCount == 1)
    }

    @Test
    func synchronize_metadataFailure_doesNotBlockVideoSync() async {
        // Given
        let metadataSyncing = MockMetadataSyncing()
        metadataSyncing.shouldFail = true

        let context = makeSUT(
            metadataSyncing: metadataSyncing
        )

        // When
        await context.sut.synchronize()

        // Then
        #expect(context.metadataSyncing.syncCallCount == 1)
        #expect(context.videoSyncing.syncCallCount == 1)
    }

    @Test
    func synchronize_videoFailure_doesNotBlockMetadataSync() async {
        // Given
        let videoSyncing = MockVideoSyncing()
        videoSyncing.shouldFail = true

        let context = makeSUT(
            videoSyncing: videoSyncing
        )

        // When
        await context.sut.synchronize()

        // Then
        #expect(context.metadataSyncing.syncCallCount == 1)
        #expect(context.videoSyncing.syncCallCount == 1)
    }

    actor SyncConcurrencyTracker {

        private(set) var activeTasks = 0
        private(set) var maximumConcurrentTasks = 0

        func taskStarted() {
            activeTasks += 1
            maximumConcurrentTasks = max(
                maximumConcurrentTasks,
                activeTasks
            )
        }

        func taskFinished() {
            activeTasks -= 1
        }

        func maxConcurrency() -> Int {
            maximumConcurrentTasks
        }
    }

    @Test
    func synchronize_runsMetadataAndVideoSyncConcurrently() async {
        // Given
        let tracker = SyncConcurrencyTracker()

        let metadataSyncing = MockMetadataSyncing()
        let videoSyncing = MockVideoSyncing()

        metadataSyncing.concurrencyTracker = tracker
        videoSyncing.concurrencyTracker = tracker

        let context = makeSUT(
            metadataSyncing: metadataSyncing,
            videoSyncing: videoSyncing
        )

        // When
        await context.sut.synchronize()

        // Then
        #expect(await tracker.maxConcurrency() == 2)
    }

    @Test
    func networkBecomesAvailable_triggersSynchronization() async {
        // Given
        let pathMonitor = MockCoordinatorNetworkPathMonitor()
        let networkMonitor = NetworkMonitor(monitor: pathMonitor)

        let context = makeSUT(
            networkMonitor: networkMonitor
        )

        // When
        pathMonitor.simulateConnection(isConnected: true)

        // Allow the connectivity callback and sync tasks to complete.
        try? await Task.sleep(for: .milliseconds(500))

        // Then
        #expect(context.metadataSyncing.syncCallCount == 1)
        #expect(context.videoSyncing.syncCallCount == 1)

        networkMonitor.stopMonitoring()
    }

    @Test
    func networkIsUnavailable_doesNotTriggerSynchronization() async {
        // Given
        let pathMonitor = MockCoordinatorNetworkPathMonitor()
        let networkMonitor = NetworkMonitor(monitor: pathMonitor)

        let context = makeSUT(
            networkMonitor: networkMonitor
        )

        // When
        pathMonitor.simulateConnection(isConnected: false)
        try? await Task.sleep(for: .milliseconds(300))

        // Then
        #expect(context.metadataSyncing.syncCallCount == 0)
        #expect(context.videoSyncing.syncCallCount == 0)

        networkMonitor.stopMonitoring()
    }

    @Test
    func networkBecomesUnavailable_doesNotTriggerSynchronization() async {
        // Given
        let pathMonitor = MockCoordinatorNetworkPathMonitor()
        let networkMonitor = NetworkMonitor(monitor: pathMonitor)

        let context = makeSUT(
            networkMonitor: networkMonitor
        )

        // When
        pathMonitor.simulateConnection(isConnected: true)
        try? await Task.sleep(for: .milliseconds(500))

        pathMonitor.simulateConnection(isConnected: false)
        try? await Task.sleep(for: .milliseconds(300))

        // Then
        #expect(context.metadataSyncing.syncCallCount == 1)
        #expect(context.videoSyncing.syncCallCount == 1)

        networkMonitor.stopMonitoring()
    }


    @Test
    func networkReconnects_triggersSynchronizationAgain() async {
        // Given
        let pathMonitor = MockCoordinatorNetworkPathMonitor()
        let networkMonitor = NetworkMonitor(monitor: pathMonitor)

        let context = makeSUT(
            networkMonitor: networkMonitor
        )

        // When - First connection
        pathMonitor.simulateConnection(isConnected: true)
        try? await Task.sleep(for: .milliseconds(500))

        // When - Network disconnects
        pathMonitor.simulateConnection(isConnected: false)
        try? await Task.sleep(for: .milliseconds(100))

        // When - Network reconnects
        pathMonitor.simulateConnection(isConnected: true)
        try? await Task.sleep(for: .milliseconds(500))

        // Then
        #expect(context.metadataSyncing.syncCallCount == 2)
        #expect(context.videoSyncing.syncCallCount == 2)

        networkMonitor.stopMonitoring()
    }

    @Test
    func synchronize_ignoresRequestWhileSynchronizationIsInProgress() async {
        // Given
        let gate = SyncSuspensionGate()
        let metadataSyncing = MockMetadataSyncing()
        metadataSyncing.suspensionGate = gate

        let context = makeSUT(metadataSyncing: metadataSyncing)

        // When
        let firstSyncTask = Task {
            await context.sut.synchronize()
        }

        await gate.waitUntilStarted()

        // Request another synchronization while the first is paused.
        await context.sut.synchronize()

        // Then
        #expect(context.metadataSyncing.syncCallCount == 1)
        #expect(context.videoSyncing.syncCallCount == 1)

        await gate.release()
        await firstSyncTask.value
    }

    @Test
    func synchronize_allowsNewRequestAfterPreviousSyncCompletes() async {
        // Given
        let context = makeSUT()

        // When - First synchronization
        await context.sut.synchronize()

        // When - Second synchronization after completion
        await context.sut.synchronize()

        // Then
        #expect(context.metadataSyncing.syncCallCount == 2)
        #expect(context.videoSyncing.syncCallCount == 2)
    }

    @Test
    func synchronize_metadataFailure_reportsMetadataError() async {
        // Given
        let metadataSyncing = MockMetadataSyncing()
        metadataSyncing.shouldFail = true

        let errorReporter = MockSyncErrorReporter()

        let context = makeSUT(
            metadataSyncing: metadataSyncing,
            errorReporter: errorReporter
        )

        // When
        await context.sut.synchronize()

        // Then
        #expect(errorReporter.reportedOperations.count == 1)
        #expect(errorReporter.reportedOperations.first == .metadata)
    }

    @Test
    func synchronize_videoFailure_reportsVideoError() async {
        // Given
        let videoSyncing = MockVideoSyncing()
        videoSyncing.shouldFail = true

        let errorReporter = MockSyncErrorReporter()

        let context = makeSUT(
            videoSyncing: videoSyncing,
            errorReporter: errorReporter
        )

        // When
        await context.sut.synchronize()

        // Then
        #expect(errorReporter.reportedOperations.count == 1)
        #expect(errorReporter.reportedOperations.first == .video)
    }

}

final class MockSyncErrorReporter: SyncErrorReporting {

    private(set) var reportedOperations: [SyncOperation] = []
    private(set) var reportedErrors: [Error] = []

    func reportSyncError(
        error: Error,
        for operation: SyncOperation
    ) {
        reportedErrors.append(error)
        reportedOperations.append(operation)
    }
}
