import Foundation

protocol APIClient: Sendable {
    nonisolated func sendRequest<T: Decodable>(
        _ request: URLRequest,
        responseType: T.Type
    ) async throws -> T
}

enum APIError: Error, LocalizedError {
    case invalidResponse
    case httpError(statusCode: Int, data: Data)
    case decodingFailed(Error)
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid server response."

        case .httpError(let statusCode, let data):
            let responseBody = String(
                data: data,
                encoding: .utf8
            ) ?? "Unable to read response body."

            return "HTTP \(statusCode): \(responseBody)"

        case .decodingFailed(let error):
            return "Response decoding failed: \(error.localizedDescription)"

        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}


