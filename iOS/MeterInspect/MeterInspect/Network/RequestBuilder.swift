import Foundation

struct RequestBuilder {

    private let configuration: APIConfigurationProviding

    init(configuration: APIConfigurationProviding) {
        self.configuration = configuration
    }

    func buildRequest(
        for endpoint: APIEndpoint,
        body: Data? = nil,
        contentType: String? = "application/json"
    ) throws -> URLRequest {

        let url = configuration.baseURL.appending(path: endpoint.path)

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.httpBody = body

        if let contentType {
            request.setValue(
                contentType,
                forHTTPHeaderField: "Content-Type"
            )
        }

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        return request
    }
}
