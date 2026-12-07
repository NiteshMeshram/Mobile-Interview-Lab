import Foundation
import UIKit

@MainActor
protocol SyncErrorReporting {
    func reportSyncError(error: Error, for operation: SyncOperation)
}

enum SyncOperation{
    case metadata
    case video
}
