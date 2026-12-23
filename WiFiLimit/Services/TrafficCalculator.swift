import Foundation

struct TrafficCalculator {
    let limitBytes: Int64

    func usedBytes(downloaded: Int64, uploaded: Int64) -> Int64 {
        max(0, downloaded) + max(0, uploaded)
    }

    func remainingBytes(used: Int64) -> Int64 {
        max(0, limitBytes - max(0, used))
    }

    func percentage(used: Int64) -> Double {
        guard limitBytes > 0 else { return 0 }
        return Double(max(0, used)) / Double(limitBytes) * 100
    }

    func gigabytes(_ bytes: Int64) -> String {
        String(format: "%.2f GB", Double(max(0, bytes)) / 1_000_000_000)
    }

    func crossedThresholds(previous: Int64,
                           current: Int64,
                           thresholds: [Int],
                           alreadyNotified: [Int]) -> [Int] {
        let oldPercent = percentage(used: previous)
        let newPercent = percentage(used: current)
        return thresholds.sorted().filter {
            oldPercent < Double($0) &&
            newPercent >= Double($0) &&
            !alreadyNotified.contains($0)
        }
    }
}
