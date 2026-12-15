
import Foundation
import Testing
@testable import MeterInspect

struct APIConfigurationTests {

    @Test
    func developmentConfiguration() {
        let configuration = APIConfiguration(
            environment: "development",
            baseURL: URL(string: "http://localhost:3000")!
        )

        #expect(configuration.environment == "development")
        #expect(configuration.baseURL.absoluteString == "http://localhost:3000")
    }

    @Test
    func stagingConfiguration() {
        let configuration = APIConfiguration(
            environment: "staging",
            baseURL: URL(string: "http://localhost:3000")!
        )

        #expect(configuration.environment == "staging")
        #expect(configuration.baseURL.absoluteString == "http://localhost:3000")
    }

    @Test
    func productionConfiguration() {
        let configuration = APIConfiguration(
            environment: "production",
            baseURL: URL(string: "http://localhost:3000")!
        )

        #expect(configuration.environment == "production")
        #expect(configuration.baseURL.absoluteString == "http://localhost:3000")
    }
}

