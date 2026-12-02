import Foundation

struct RequestBuilder {

    private let baseURL: URL

    init(baseURL: URL) {
        self.baseURL = baseURL
    }

    func buildRequest(
        for endpoint: APIEndpoint,
        body: Data? = nil
    ) throws -> URLRequest {

        let url = baseURL.appending(path: endpoint.path)

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.httpBody = body

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        return request
    }
}
