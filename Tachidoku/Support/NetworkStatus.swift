//
//  NetworkStatus.swift
//  Tachidoku
//
//  Watches the network path so the reader can keep its page loading small on a
//  metered connection when "Load ahead only on Wi-Fi" is on.
//

import Foundation
import Network

final class NetworkStatus: @unchecked Sendable {
    static let shared = NetworkStatus()

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "Tachidoku.network-status")
    private let lock = NSLock()
    private var path: NWPath?

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            self.lock.lock()
            self.path = path
            self.lock.unlock()
        }
        monitor.start(queue: queue)
    }

    /// Whether the device is on Wi-Fi (or another unmetered connection). Unknown paths are
    /// treated as unmetered so loading is never held up before the monitor's first answer.
    var isOnWiFi: Bool {
        lock.lock()
        defer { lock.unlock() }
        guard let path, path.status == .satisfied else { return true }
        if path.usesInterfaceType(.wifi) || path.usesInterfaceType(.wiredEthernet) {
            return true
        }
        return !path.isExpensive
    }
}
