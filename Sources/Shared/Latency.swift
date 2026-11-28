import Foundation
import Network

/// TCP 握手延迟测量（毫秒，-1 表示不通）
enum Latency {
    static func measure(host: String, port: Int, timeout: TimeInterval = 6) async -> Int {
        await withCheckedContinuation { cont in
            guard let nwPort = NWEndpoint.Port(rawValue: UInt16(port)) else {
                cont.resume(returning: -1)
                return
            }
            let conn = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
            let start = Date()
            let lock = NSLock()
            var finished = false

            func finish(_ value: Int) {
                lock.lock()
                if finished { lock.unlock(); return }
                finished = true
                lock.unlock()
                conn.cancel()
                cont.resume(returning: value)
            }

            conn.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    finish(max(1, Int(Date().timeIntervalSince(start) * 1000)))
                case .failed, .waiting:
                    finish(-1)
                default:
                    break
                }
            }
            conn.start(queue: .global(qos: .userInitiated))
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { finish(-1) }
        }
    }
}
