import Foundation

final class BackendHealthService: BackendHealthChecking {

    private let configuration: APIConfigurationProviding
    private let apiClient: APIClient

    init(
        configuration: APIConfigurationProviding,
        apiClient: APIClient
    ) {
        self.configuration = configuration
        self.apiClient = apiClient
    }

    func checkHealth() async throws -> BackendHealth {
        let healthURL = configuration.baseURL
            .appendingPathComponent("health")

        var request = URLRequest(url: healthURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 10

        let health = try await apiClient.sendRequest(
            request,
            responseType: BackendHealth.self
        )

        guard health.isHealthy else {
            throw APIError.invalidResponse
        }

        return health
    }
}

