import Foundation

struct ConsoleSyncErrorReporter: SyncErrorReporting {
    func reportSyncError(error: any Error, for operation: SyncOperation) {
        print(
            "[Sync Error] \(operation): \(error.localizedDescription)"
        )
    }    
}

