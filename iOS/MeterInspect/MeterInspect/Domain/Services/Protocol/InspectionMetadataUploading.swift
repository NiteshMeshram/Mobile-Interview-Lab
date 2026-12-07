import Foundation
import UIKit

protocol InspectionMetadataUploading {
    func uploadMetadata(for inspection: Inspection) async throws
}

