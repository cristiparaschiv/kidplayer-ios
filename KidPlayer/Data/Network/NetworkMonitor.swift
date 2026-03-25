import Foundation
import Network
import os

enum NetworkState: Equatable {
    case wifi
    case cellular
    case offline

    var isOnline: Bool {
        self != .offline
    }
}

/// Monitors network connectivity using NWPathMonitor.
/// Provides real-time updates via @Observable for SwiftUI integration.
@Observable
final class NetworkMonitor {
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.kidplayer.networkmonitor")
    private let logger = Logger(subsystem: "com.kidplayer.app", category: "Network")

    private(set) var state: NetworkState = .offline
    private(set) var isOnline: Bool = false

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let newState: NetworkState
            if path.status == .satisfied {
                if path.usesInterfaceType(.wifi) {
                    newState = .wifi
                } else if path.usesInterfaceType(.cellular) {
                    newState = .cellular
                } else {
                    newState = .wifi // wired or other connected
                }
            } else {
                newState = .offline
            }

            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.state != newState {
                    self.logger.info("Network state changed: \(String(describing: newState))")
                }
                self.state = newState
                self.isOnline = newState.isOnline
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}
