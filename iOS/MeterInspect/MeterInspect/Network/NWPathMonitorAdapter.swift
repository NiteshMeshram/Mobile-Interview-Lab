import Foundation
import Network

final class NWPathMonitorAdapter: NetworkPathMonitoring, @unchecked Sendable {

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NWPathMonitorAdapter")

    func start(
        updateHandler: @escaping @Sendable (Bool) -> Void
    ) {
        monitor.pathUpdateHandler = { path in
            updateHandler(path.status == .satisfied)
        }

        monitor.start(queue: queue)
    }

    func cancel() {
        monitor.cancel()
    }
}

