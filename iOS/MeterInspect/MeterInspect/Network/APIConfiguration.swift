
import Foundation

protocol APIConfigurationProviding {
    var environment: String { get }
    var baseURL: URL { get }
}

struct APIConfiguration: APIConfigurationProviding {

    let environment: String
    let baseURL: URL

    init(bundle: Bundle = .main) {
        let environment = bundle.object(
            forInfoDictionaryKey: "APP_ENVIRONMENT"
        ) as? String

        let baseURLString = bundle.object(
            forInfoDictionaryKey: "API_BASE_URL"
        ) as? String

        print("APP_ENVIRONMENT:", environment ?? "MISSING")
        print("API_BASE_URL:", baseURLString ?? "MISSING")

        guard
            let environment,
            let baseURLString,
            let baseURL = URL(string: baseURLString),
            let scheme = baseURL.scheme,
            ["http", "https"].contains(scheme),
            let host = baseURL.host,
            !host.isEmpty
                else {
            fatalError("Invalid API configuration in Info.plist")
        }

        self.environment = environment
        self.baseURL = baseURL
    }

    init(environment: String, baseURL: URL) {
        self.environment = environment
        self.baseURL = baseURL
    }
}

