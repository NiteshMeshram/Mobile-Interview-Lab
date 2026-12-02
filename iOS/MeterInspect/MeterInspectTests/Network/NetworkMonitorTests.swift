import Foundation
import Testing
@testable import MeterInspect

@MainActor
struct NetworkMonitorTests {

    @Test
    func initialState_isDisconnected() {
        // Given
        let mockMonitor = MockNetworkPathMonitor()

        // When
        let sut = NetworkMonitor(monitor: mockMonitor)

        // Then
        #expect(sut.isConnected == false)
    }

    @Test
    func networkBecomesAvailable_updatesConnectionState() async {
        // Given
        let mockMonitor = MockNetworkPathMonitor()
        let sut = NetworkMonitor(monitor: mockMonitor)

        // When
        mockMonitor.simulateConnection(isConnected: true)
        await Task.yield()

        // Then
        #expect(sut.isConnected == true)
    }

    @Test
    func networkBecomesUnavailable_updatesConnectionState() async {
        // Given
        let mockMonitor = MockNetworkPathMonitor()
        let sut = NetworkMonitor(monitor: mockMonitor)

        // When
        mockMonitor.simulateConnection(isConnected: true)
        await Task.yield()

        mockMonitor.simulateConnection(isConnected: false)
        await Task.yield()

        // Then
        #expect(sut.isConnected == false)
    }

    @Test
    func monitorStarts_whenNetworkMonitorIsInitialized() {
        // Given
        let mockMonitor = MockNetworkPathMonitor()

        // When
        let sut = NetworkMonitor(monitor: mockMonitor)

        // Then
        #expect(mockMonitor.startCallCount == 1)
    }


    @Test
    func stopMonitoring_cancelsNetworkMonitor() {
        // Given
        let mockMonitor = MockNetworkPathMonitor()
        let sut = NetworkMonitor(monitor: mockMonitor)

        // When
        sut.stopMonitoring()

        // Then
        #expect(mockMonitor.cancelCallCount == 1)
    }

}

private final class MockNetworkPathMonitor:
    NetworkPathMonitoring,
    @unchecked Sendable {

    private let lock = NSLock()

    private var handler: (@Sendable (Bool) -> Void)?

    private var startCount = 0
    private var cancelCount = 0

    var startCallCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return startCount
    }

    var cancelCallCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return cancelCount
    }

    func start(
        updateHandler: @escaping @Sendable (Bool) -> Void
    ) {
        lock.lock()
        startCount += 1
        handler = updateHandler
        lock.unlock()
    }

    func simulateConnection(isConnected: Bool) {
        lock.lock()
        let currentHandler = handler
        lock.unlock()

        currentHandler?(isConnected)
    }

    func cancel() {
        lock.lock()
        cancelCount += 1
        handler = nil
        lock.unlock()
    }
}

