import Foundation

protocol APIClient: Sendable {
    func sendRequest<T: Decodable>(
        _ request: URLRequest,
        responseType: T.Type
    ) async throws -> T
}


enum APIError: Error {
    case invalidResponse
    case httpError(statusCode: Int, data: Data)
    case decodingFailed(Error)
    case networkError(Error)
}

