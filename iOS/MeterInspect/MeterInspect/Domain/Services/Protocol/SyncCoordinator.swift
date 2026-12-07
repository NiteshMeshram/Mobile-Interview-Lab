import SwiftUI

@MainActor
protocol SyncCoordinator {
    func synchronize() async
}

