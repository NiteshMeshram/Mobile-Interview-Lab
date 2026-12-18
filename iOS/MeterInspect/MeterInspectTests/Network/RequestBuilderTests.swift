
import Foundation
import Testing
@testable import MeterInspect

@Suite("Request Builder Tests")
struct RequestBuilderTests {

    private let configuration = APIConfiguration(
        environment: "development",
        baseURL: URL(string: "http://localhost:3000")!
    )

    private var sut: RequestBuilder {
        RequestBuilder(configuration: configuration)
    }

    @Test("Builds request with correct URL")
    func buildsRequestWithCorrectURL() throws {
        let request = try sut.buildRequest(for: .createInspection)

        #expect(
            request.url?.absoluteString ==
            configuration.baseURL.appending(path: "/api/inspections").absoluteString
        )
    }

    @Test("Uses correct HTTP method")
    func usesCorrectHTTPMethod() throws {
        let request = try sut.buildRequest(for: .createInspection)

        #expect(request.httpMethod == "POST")
    }

    @Test("Sets default JSON content type")
    func setsDefaultContentType() throws {
        let request = try sut.buildRequest(for: .createInspection)

        #expect(
            request.value(forHTTPHeaderField: "Content-Type") ==
            "application/json"
        )
    }

    @Test("Sets JSON accept header")
    func setsAcceptHeader() throws {
        let request = try sut.buildRequest(for: .createInspection)

        #expect(
            request.value(forHTTPHeaderField: "Accept") ==
            "application/json"
        )
    }

    @Test("Sets request body")
    func setsRequestBody() throws {
        let body = Data(#"{"readings":125.5}"#.utf8)

        let request = try sut.buildRequest(
            for: .createInspection,
            body: body
        )

        #expect(request.httpBody == body)
    }

    @Test("Supports custom content type")
    func supportsCustomContentType() throws {
        let request = try sut.buildRequest(
            for: .uploadInspectionVideo(id: UUID()),
            contentType: "multipart/form-data; boundary=test-boundary"
        )

        #expect(
            request.value(forHTTPHeaderField: "Content-Type") ==
            "multipart/form-data; boundary=test-boundary"
        )
    }

    @Test("Can omit content type")
    func canOmitContentType() throws {
        let request = try sut.buildRequest(
            for: .createInspection,
            contentType: nil
        )

        #expect(
            request.value(forHTTPHeaderField: "Content-Type") == nil
        )
    }

    @Test("GET endpoint does not automatically include a body")
    func getRequestHasNoBodyByDefault() throws {
        let request = try sut.buildRequest(for: .fetchInspections)

        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
    }
}

