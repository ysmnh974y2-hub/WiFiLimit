import Foundation
import Darwin
import Network

enum WiFiMonitorError: LocalizedError {
    case wifiNotActive
    case countersUnavailable

    var errorDescription: String? {
        switch self {
        case .wifiNotActive:
            return "Зараз немає активного Wi-Fi з'єднання."
        case .countersUnavailable:
            return "Системні лічильники Wi-Fi недоступні на цьому пристрої."
        }
    }
}

struct WiFiTrafficSnapshot {
    let receivedBytes: UInt64
    let sentBytes: UInt64
    let timestamp: Date
}

/// Experimental only:
/// iOS does not provide a supported, guaranteed API for total device Wi-Fi usage.
/// This implementation samples BSD interface counters while NWPathMonitor reports Wi-Fi.
/// Interface names are not a public contract; matching "en*" is only a heuristic.
final class WiFiInterfaceMonitor {
    private let pathMonitor = NWPathMonitor()
    private let pathQueue = DispatchQueue(label: "WiFiLimit.path-monitor")
    private let lock = NSLock()
    private var wifiIsActive = false

    init() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            self?.lock.lock()
            self?.wifiIsActive = path.status == .satisfied && path.usesInterfaceType(.wifi)
            self?.lock.unlock()
        }
        pathMonitor.start(queue: pathQueue)
    }

    deinit {
        pathMonitor.cancel()
    }

    func readSnapshot() throws -> WiFiTrafficSnapshot {
        lock.lock()
        let isWiFi = wifiIsActive
        lock.unlock()

        guard isWiFi else { throw WiFiMonitorError.wifiNotActive }

        var first: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first) == 0, let head = first else {
            throw WiFiMonitorError.countersUnavailable
        }
        defer { freeifaddrs(head) }

        var received: UInt64 = 0
        var sent: UInt64 = 0
        var foundCandidate = false
        var cursor: UnsafeMutablePointer<ifaddrs>? = head

        while let current = cursor {
            let item = current.pointee
            defer { cursor = item.ifa_next }

            guard let address = item.ifa_addr,
                  Int32(address.pointee.sa_family) == AF_LINK,
                  let rawData = item.ifa_data else { continue }

            let interfaceName = String(cString: item.ifa_name)
            // Heuristic, not a guaranteed Wi-Fi interface identifier.
            guard interfaceName.hasPrefix("en") else { continue }

            let stats = rawData.assumingMemoryBound(to: if_data.self).pointee
            received &+= UInt64(max(0, stats.ifi_ibytes))
            sent &+= UInt64(max(0, stats.ifi_obytes))
            foundCandidate = true
        }

        guard foundCandidate else { throw WiFiMonitorError.countersUnavailable }

        return WiFiTrafficSnapshot(
            receivedBytes: received,
            sentBytes: sent,
            timestamp: .now
        )
    }
}
