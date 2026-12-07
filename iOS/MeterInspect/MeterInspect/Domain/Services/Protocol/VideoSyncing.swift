import SwiftUI

@MainActor
protocol VideoSyncing {
    func syncPendingVideos() async throws
}

