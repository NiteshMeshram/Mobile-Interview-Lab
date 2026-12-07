import SwiftUI

struct NetworkMonitorTestView: View {

    @StateObject private var networkMonitor = NetworkMonitor()

    var body: some View {
        VStack(spacing: 20) {

            Text("Network Connectivity")
                .font(.title2)
                .bold()

            Image(
                systemName: networkMonitor.isConnected
                ? "wifi"
                : "wifi.slash"
            )
            .font(.system(size: 50))

            Text(
                networkMonitor.isConnected
                ? "Connected"
                : "Disconnected"
            )
            .font(.headline)
            .foregroundStyle(
                networkMonitor.isConnected ? .green : .red
            )
        }
        .padding()
    }
}

