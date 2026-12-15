import Foundation

/// Converts an inspection into a request DTO and sends the metadata upload API request to the backend.

@MainActor
final class InspectionAPIService: InspectionMetadataUploading {
    private let apiClient: APIClient
    private let requestBuilder: RequestBuilder

    init(
        apiClient: APIClient,
        requestBuilder: RequestBuilder
    ) {
        self.apiClient = apiClient
        self.requestBuilder = requestBuilder
    }

    func uploadMetadata(for inspection: Inspection) async throws {

        // 1. Convert domain model into request DTO
        let dto = InspectionRequestDTO(inspection: inspection)

        // 2. Encode request body
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        let body = try encoder.encode(dto)

        // 3. Build API request
        let request = try requestBuilder.buildRequest(
            for: .createInspection,
            body: body
        )

        // 4. Decode backend response envelope.
        let _: APIResponseDTO<InspectionResponseDTO> =
        try await apiClient.sendRequest(
            request,
            responseType: APIResponseDTO<InspectionResponseDTO>.self
        )
    }
}
