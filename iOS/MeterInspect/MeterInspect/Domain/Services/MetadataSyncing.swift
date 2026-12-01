import SwiftUI

@MainActor
protocol MetadataSyncing {
    func syncPendingMetadata() async throws

}

