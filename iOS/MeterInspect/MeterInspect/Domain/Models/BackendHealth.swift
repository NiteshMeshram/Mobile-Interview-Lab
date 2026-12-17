import Foundation

struct BackendHealth: Decodable, Sendable {
    let status: String
    let message: String
    let timestamp: Date

    var isHealthy: Bool {
        status == "success"
    }
}

