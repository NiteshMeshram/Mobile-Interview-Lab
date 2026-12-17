import Foundation
import Combine

@MainActor
final class BackendHealthViewModel: ObservableObject {

    enum State {
        case checking
        case healthy
        case unavailable
    }

    @Published private(set) var state: State = .checking

    private let healthChecking: BackendHealthChecking

    init(healthChecking: BackendHealthChecking) {
        self.healthChecking = healthChecking
    }

    func checkHealth() async {
        state = .checking

        do {
            let health = try await healthChecking.checkHealth()
            state = health.isHealthy ? .healthy : .unavailable
        } catch {
            print(
                "[Backend Health Check Error]",
                error.localizedDescription
            )
            state = .unavailable
        }
    }
}

