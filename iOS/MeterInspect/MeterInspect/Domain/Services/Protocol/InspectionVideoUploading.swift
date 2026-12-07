import Foundation

@MainActor
protocol InspectionVideoUploading {
    func uploadVideo(for inspection: Inspection) async throws
}

