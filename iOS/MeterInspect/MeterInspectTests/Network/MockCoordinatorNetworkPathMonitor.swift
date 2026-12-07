import Foundation
import Testing
@testable import MeterInspect

final class MockCoordinatorNetworkPathMonitor: NetworkPathMonitoring, @unchecked Sendable {

    private let lock = NSLock()
    private var updateHandler: (@Sendable (Bool) -> Void)?

    func start(
        updateHandler: @escaping @Sendable (Bool) -> Void
    ) {
        lock.lock()
        self.updateHandler = updateHandler
        lock.unlock()
    }

    func simulateConnection(isConnected: Bool) {
        lock.lock()
        let handler = updateHandler
        lock.unlock()

        handler?(isConnected)
    }

    func cancel() {
        lock.lock()
        updateHandler = nil
        lock.unlock()
    }
}
