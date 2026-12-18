import Foundation

protocol BackendHealthChecking: Sendable {
    func checkHealth() async throws -> BackendHealth
}

