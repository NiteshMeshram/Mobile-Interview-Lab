import Foundation
import Network
import Combine

@MainActor
final class NetworkMonitor: ObservableObject {
    @Published private(set) var isConnected = false

    private let monitor: any NetworkPathMonitoring

    init(monitor: (any NetworkPathMonitoring)? = nil) {
        let networkMonitor = monitor ?? NWPathMonitorAdapter()
        self.monitor = networkMonitor

        networkMonitor.start { [weak self] connected in
            Task { @MainActor [weak self] in
                self?.isConnected = connected
            }
        }
    }

    func stopMonitoring() {
        monitor.cancel()
    }
}

