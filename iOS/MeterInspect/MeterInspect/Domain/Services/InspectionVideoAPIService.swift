import Foundation

@MainActor
final class InspectionVideoAPIService: InspectionVideoUploading {

    private let configuration: APIConfigurationProviding
    private let apiClient: APIClient
    private let videoStorageService: VideoStorageService

    private let maximumFileSize: Int64 = 100 * 1024 * 1024

    init(
        configuration: APIConfigurationProviding,
        apiClient: APIClient,
        videoStorageService: VideoStorageService
    ) {
        self.configuration = configuration
        self.apiClient = apiClient
        self.videoStorageService = videoStorageService
    }


    func uploadVideo(for inspection: Inspection) async throws {

        // 1. Validate local video path.
        guard let videoFilePath = inspection.videoFilePath else {
            throw VideoUploadError.videoPathMissing
        }

        guard let videoURL = await videoStorageService.videoURL(
            for: videoFilePath
        ) else {
            print("[Video Upload] Video file not found:", videoFilePath)
            throw VideoUploadError.videoFileNotFound
        }

        print("[Video Upload] Stored path:", videoFilePath)
        print("[Video Upload] Resolved path:", videoURL.path)
        print("[Video Upload] File exists: true")

        // 2. Validate file extension and determine MIME type.
        let fileExtension = videoURL.pathExtension.lowercased()

        guard ["mov", "mp4"].contains(fileExtension) else {
            throw VideoUploadError.unsupportedFileFormat
        }

        let mimeType = fileExtension == "mov"
        ? "video/quicktime"
        : "video/mp4"

        // 3. Read video file.
        let videoData = try Data(contentsOf: videoURL)

        guard !videoData.isEmpty else {
            throw VideoUploadError.emptyVideoFile
        }

        guard Int64(videoData.count) <= maximumFileSize else {
            throw VideoUploadError.fileSizeExceeded
        }

        // 4. Create multipart request.
        let boundary = "Boundary-\(UUID().uuidString)"

        let requestURL = configuration.baseURL
            .appendingPathComponent("api")
            .appendingPathComponent("inspections")
            .appendingPathComponent(inspection.id.uuidString)
            .appendingPathComponent("video")

        var request = URLRequest(url: requestURL)
        request.httpMethod = "POST"
        request.timeoutInterval = 120

        request.setValue(
            "multipart/form-data; boundary=\(boundary)",
            forHTTPHeaderField: "Content-Type"
        )

        request.httpBody = createMultipartBody(
            videoData: videoData,
            fileName: videoURL.lastPathComponent,
            mimeType: mimeType,
            boundary: boundary
        )

        // 5. Upload video and decode response.
        let _: VideoUploadResponseDTO = try await apiClient.sendRequest(
            request,
            responseType: VideoUploadResponseDTO.self
        )
    }


    private func createMultipartBody(
        videoData: Data,
        fileName: String,
        mimeType: String,
        boundary: String
    ) -> Data {

        var body = Data()

        body.append("--\(boundary)\r\n")
        body.append(
            "Content-Disposition: form-data; name=\"video\"; filename=\"\(fileName)\"\r\n"
        )
        body.append("Content-Type: \(mimeType)\r\n\r\n")
        body.append(videoData)
        body.append("\r\n")
        body.append("--\(boundary)--\r\n")

        return body
    }
}

// MARK: - Upload Response

// MARK: - Upload Response

private struct VideoUploadResponseDTO: Decodable, Sendable {
    let status: String
    let message: String
    let video: VideoDetailsDTO

    struct VideoDetailsDTO: Decodable, Sendable {
        let inspectionID: String
        let objectKey: String
        let fileName: String
        let contentType: String
        let fileSize: Int
        let uploadedAt: Date
    }
}

// MARK: - Errors

enum VideoUploadError: LocalizedError {

    case videoPathMissing
    case videoFileNotFound
    case unsupportedFileFormat
    case emptyVideoFile
    case fileSizeExceeded

    var errorDescription: String? {
        switch self {
        case .videoPathMissing:
            return "Video file path is missing."

        case .videoFileNotFound:
            return "Video file could not be found."

        case .unsupportedFileFormat:
            return "Only MOV and MP4 video files are supported."

        case .emptyVideoFile:
            return "Video file is empty."

        case .fileSizeExceeded:
            return "Video file exceeds the 100 MB limit."
        }
    }
}

// MARK: - Data Helper

private extension Data {

    mutating func append(_ string: String) {
        guard let data = string.data(using: .utf8) else {
            return
        }

        append(data)
    }
}

