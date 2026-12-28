// DēGlitch DGP1 UDP echo client. This file is compiled into the PacketTunnel target.
import Foundation
import Network

enum UnderlayProbeClient {
    static func measure(host: String, port: Int, samples: Int, timeoutMs: Int) -> [String: Any] {
        guard let numericPort = NWEndpoint.Port(rawValue: UInt16(port)) else {
            return failure(host: host, port: port, samples: samples, error: "Invalid UDP port.")
        }
        var rtts: [Double] = []
        var interfaceNames = Set<String>()
        var lastError: String?
        guard let requiredInterface = selectPhysicalInterface(timeoutMs: timeoutMs) else {
            return failure(host: host, port: port, samples: samples,
                            error: "Network.framework did not expose an active physical underlay interface.")
        }

        for _ in 0..<samples {
            let nonce = (0..<16).map { _ in UInt8.random(in: 0...255) }
            let packet = Data([0x44, 0x47, 0x50, 0x31] + nonce)
            let parameters = NWParameters.udp
            // Explicitly require the physical interface. Merely observing that
            // a path has Wi-Fi/cellular available is not proof that the socket
            // used it; requiring the interface prevents capture by the active
            // DēGlitch Packet Tunnel route.
            parameters.requiredInterface = requiredInterface
            let connection = NWConnection(to: .hostPort(host: NWEndpoint.Host(host), port: numericPort), using: parameters)
            let queue = DispatchQueue(label: "com.codexa.deglitch.underlay.", qos: .utility)
            let semaphore = DispatchSemaphore(value: 0)
            let lock = NSLock()
            var completed = false
            var sampleRtt: Double?
            var sampleInterface: String?
            var sampleError: String?
            let started = DispatchTime.now().uptimeNanoseconds

            func finish(_ rtt: Double? = nil, interface: String? = nil, error: String? = nil) {
                lock.lock()
                guard !completed else { lock.unlock(); return }
                completed = true
                sampleRtt = rtt
                sampleInterface = interface
                sampleError = error
                lock.unlock()
                connection.cancel()
                semaphore.signal()
            }

            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    guard let path = connection.currentPath,
                          path.availableInterfaces.contains(where: { $0.name == requiredInterface.name && path.usesInterfaceType($0.type) }),
                          requiredInterface.type == .wifi || requiredInterface.type == .cellular || requiredInterface.type == .wiredEthernet else {
                        finish(error: "The UDP connection did not confirm the required physical underlay interface.")
                        return
                    }
                    lock.lock()
                    interfaceNames.insert(requiredInterface.name)
                    lock.unlock()
                    connection.send(content: packet, completion: .contentProcessed { sendError in
                        if let sendError = sendError {
                            finish(error: sendError.localizedDescription)
                            return
                        }
                        connection.receiveMessage { content, _, _, receiveError in
                            if let receiveError = receiveError {
                                finish(error: receiveError.localizedDescription)
                                return
                            }
                            guard content == packet else {
                                finish(error: "UDP echo nonce validation failed.")
                                return
                            }
                            let elapsed = Double(DispatchTime.now().uptimeNanoseconds - started) / 1_000_000.0
                            finish(rtt: elapsed, interface: requiredInterface.name)
                        }
                    })
                case .failed(let error):
                    finish(error: error.localizedDescription)
                case .cancelled:
                    break
                default:
                    break
                }
            }
            connection.start(queue: queue)
            queue.asyncAfter(deadline: .now() + .milliseconds(timeoutMs)) {
                finish(error: "UDP echo timeout.")
            }
            _ = semaphore.wait(timeout: .now() + .milliseconds(timeoutMs + 250))
            if let sampleRtt { rtts.append(sampleRtt) }
            if let sampleInterface { interfaceNames.insert(sampleInterface) }
            if let sampleError { lastError = sampleError }
        }

        let interface = interfaceNames.sorted().joined(separator: ",")
        return [
            "host": host,
            "port": port,
            "attempts": samples,
            "responses": rtts.count,
            "rttSamplesMs": rtts,
            "routeKind": interfaceNames.isEmpty ? "unknown" : "underlay",
            "platform": "darwin",
            "interfaceName": interface,
            "error": rtts.isEmpty ? (lastError ?? "No valid UDP echo responses.") as Any : NSNull(),
        ]
    }

    private static func selectPhysicalInterface(timeoutMs: Int) -> NWInterface? {
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "com.codexa.deglitch.underlay-path", qos: .utility)
        let semaphore = DispatchSemaphore(value: 0)
        let lock = NSLock()
        var selected: NWInterface?
        var completed = false
        monitor.pathUpdateHandler = { path in
            lock.lock()
            if !completed, path.status == .satisfied,
               let physical = path.availableInterfaces.first(where: {
                   ($0.type == .wifi || $0.type == .cellular || $0.type == .wiredEthernet) &&
                   path.usesInterfaceType($0.type)
               }) {
                selected = physical
                completed = true
                lock.unlock()
                semaphore.signal()
                return
            }
            lock.unlock()
        }
        monitor.start(queue: queue)
        _ = semaphore.wait(timeout: .now() + .milliseconds(timeoutMs))
        monitor.cancel()
        return selected
    }

    private static func failure(host: String, port: Int, samples: Int, error: String) -> [String: Any] {
        ["host": host, "port": port, "attempts": samples, "responses": 0,
         "rttSamplesMs": [Double](), "routeKind": "unknown", "platform": "darwin",
         "interfaceName": "", "error": error]
    }
}
