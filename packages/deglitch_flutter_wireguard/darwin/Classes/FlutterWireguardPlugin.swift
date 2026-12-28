import Flutter
import Foundation
import Network
import NetworkExtension
import Darwin

/// Darwin bridge for WireGuard tunnel lifecycle and DēGlitch underlay probes.
/// The actual packet tunnel provider lives in the app's PacketTunnel extension.
public final class FlutterWireguardPlugin: NSObject, FlutterPlugin {
    private static let tunnelChannelName = "flutter_wireguard_darwin"
    private static let autoConnectChannelName = "deglitch/autoconnect_native"
    private static let providerBundleIdentifier = "codexa.com.deGlitch.PacketTunnel"
    private static let namesKey = "deglitch.wireguard.darwin.tunnelNames.v1"

    private let tunnelChannel: FlutterMethodChannel
    private let autoConnectChannel: FlutterMethodChannel
    private var statusTimer: Timer?
    private var lastPublishedState: String?

    init(messenger: FlutterBinaryMessenger) {
        tunnelChannel = FlutterMethodChannel(name: Self.tunnelChannelName, binaryMessenger: messenger)
        autoConnectChannel = FlutterMethodChannel(name: Self.autoConnectChannelName, binaryMessenger: messenger)
        super.init()
        DispatchQueue.main.async { [weak self] in
            self?.statusTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
                self?.publishTunnelStatusIfChanged()
            }
        }
    }

    deinit { statusTimer?.invalidate() }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = FlutterWireguardPlugin(messenger: registrar.messenger())
        registrar.addMethodCallDelegate(instance, channel: instance.tunnelChannel)
        registrar.addMethodCallDelegate(instance, channel: instance.autoConnectChannel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "start", "stop", "status", "tunnelNames", "backend":
            handleTunnelCall(call, result: result)
        case "capabilities", "probeUnderlay", "configureAutoConnect", "activeGatewayId", "setActiveGatewayId":
            handleAutoConnectCall(call, result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func publishTunnelStatusIfChanged() {
        loadManager { [weak self] manager, _ in
            guard let self = self else { return }
            let status = manager?.connection.status ?? .invalid
            let state: String
            switch status {
            case .connected: state = "UP"
            case .connecting, .reasserting, .disconnecting: state = "TOGGLE"
            case .disconnected, .invalid: state = "DOWN"
            @unknown default: state = "DOWN"
            }
            guard state != self.lastPublishedState else { return }
            self.lastPublishedState = state
            let name = (manager?.protocolConfiguration as? NETunnelProviderProtocol)?.providerConfiguration?["tunnelName"] as? String ?? "deglitch"
            self.tunnelChannel.invokeMethod("onTunnelStatus", arguments: ["name": name, "state": state, "rx": 0, "tx": 0, "handshake": 0])
        }
    }

    private func handleTunnelCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "start":
            guard let args = call.arguments as? [String: Any],
                  let name = args["name"] as? String,
                  let config = args["config"] as? String,
                  !name.isEmpty, !config.isEmpty else {
                result(FlutterError(code: "INVALID_CONFIG", message: "A tunnel name and WireGuard config are required.", details: nil))
                return
            }
            startTunnel(name: name, config: config, result: result)
        case "stop":
            stopTunnel(result: result)
        case "status":
            readStatus(result: result)
        case "tunnelNames":
            result(UserDefaults.standard.stringArray(forKey: Self.namesKey) ?? [])
        case "backend":
            result(["kind": "userspace", "detail": "WireGuardKit packet-tunnel extension"])
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func loadManager(_ completion: @escaping (NETunnelProviderManager?, Error?) -> Void) {
        NETunnelProviderManager.loadAllFromPreferences { managers, error in
            if let error = error { completion(nil, error); return }
            let manager = (managers ?? []).first { candidate in
                guard let proto = candidate.protocolConfiguration as? NETunnelProviderProtocol else { return false }
                return proto.providerBundleIdentifier == Self.providerBundleIdentifier
            }
            completion(manager, nil)
        }
    }

    private func startTunnel(name: String, config: String, result: @escaping FlutterResult) {
        loadManager { manager, loadError in
            if let loadError = loadError {
                result(FlutterError(code: "PREFERENCES_LOAD_FAILED", message: loadError.localizedDescription, details: nil)); return
            }
            let target = manager ?? NETunnelProviderManager()
            let wasConnected = target.connection.status == .connected || target.connection.status == .reasserting
            let oldConfiguration = target.protocolConfiguration as? NETunnelProviderProtocol
            let oldProviderConfiguration = oldConfiguration?.providerConfiguration
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = Self.providerBundleIdentifier
            proto.serverAddress = "DēGlitch WireGuard"
            proto.providerConfiguration = ["wgQuickConfig": config, "tunnelName": name]
            target.protocolConfiguration = proto
            target.localizedDescription = "DēGlitch"
            target.isEnabled = true
            target.saveToPreferences { saveError in
                if let saveError = saveError {
                    result(FlutterError(code: "PREFERENCES_SAVE_FAILED", message: saveError.localizedDescription, details: nil)); return
                }
                target.loadFromPreferences { reloadError in
                    if let reloadError = reloadError {
                        result(FlutterError(code: "PREFERENCES_RELOAD_FAILED", message: reloadError.localizedDescription, details: nil)); return
                    }
                    if wasConnected, let session = target.connection as? NETunnelProviderSession {
                        let request: [String: Any] = ["op": "updateConfig", "wgQuickConfig": config, "tunnelName": name]
                        do {
                            let payload = try JSONSerialization.data(withJSONObject: request)
                            try session.sendProviderMessage(payload) { response in
                                let object = response.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
                                let ok = object?["ok"] as? Bool == true
                                if ok {
                                    self.rememberTunnel(name)
                                    result(nil)
                                } else {
                                    // Restore the last persisted profile metadata if the provider rejects the update.
                                    if let oldProviderConfiguration = oldProviderConfiguration {
                                        let rollback = NETunnelProviderProtocol()
                                        rollback.providerBundleIdentifier = Self.providerBundleIdentifier
                                        rollback.serverAddress = "DēGlitch WireGuard"
                                        rollback.providerConfiguration = oldProviderConfiguration
                                        target.protocolConfiguration = rollback
                                        target.saveToPreferences(completionHandler: { _ in })
                                    }
                                    result(FlutterError(code: "UPDATE_FAILED", message: object?["error"] as? String ?? "The active Packet Tunnel provider rejected the profile update.", details: nil))
                                }
                            }
                        } catch {
                            result(FlutterError(code: "UPDATE_MESSAGE_FAILED", message: error.localizedDescription, details: nil))
                        }
                    } else {
                        do {
                            try target.connection.startVPNTunnel()
                            self.rememberTunnel(name)
                            result(nil)
                        } catch {
                            result(FlutterError(code: "START_FAILED", message: error.localizedDescription, details: nil))
                        }
                    }
                }
            }
        }
    }

    private func rememberTunnel(_ name: String) {
        var names = UserDefaults.standard.stringArray(forKey: Self.namesKey) ?? []
        if !names.contains(name) { names.append(name) }
        UserDefaults.standard.set(names, forKey: Self.namesKey)
    }

    private func stopTunnel(result: @escaping FlutterResult) {
        loadManager { manager, error in
            if let error = error {
                result(FlutterError(code: "PREFERENCES_LOAD_FAILED", message: error.localizedDescription, details: nil)); return
            }
            guard let manager,
                  let session = manager.connection as? NETunnelProviderSession,
                  session.status == .connected || session.status == .reasserting else {
                manager?.connection.stopVPNTunnel()
                result(nil)
                return
            }
            // A user-initiated Disconnect is an explicit pause of persistent
            // Auto-connect. The Packet Tunnel extension keeps its policy only
            // for unexpected/system interruptions, not after a manual stop.
            do {
                let request: [String: Any] = ["op": "configureAutoConnect", "enabled": false, "profiles": []]
                let payload = try JSONSerialization.data(withJSONObject: request)
                try session.sendProviderMessage(payload) { _ in
                    manager.connection.stopVPNTunnel()
                    result(nil)
                }
            } catch {
                // Still honour the manual stop; the Flutter preference is also
                // saved locally before this native call.
                manager.connection.stopVPNTunnel()
                result(nil)
            }
        }
    }

    private func readStatus(result: @escaping FlutterResult) {
        loadManager { manager, error in
            if let error = error {
                result(FlutterError(code: "STATUS_FAILED", message: error.localizedDescription, details: nil)); return
            }
            let status = manager?.connection.status ?? .invalid
            let state: String
            switch status {
            case .connected: state = "UP"
            case .connecting, .reasserting, .disconnecting: state = "TOGGLE"
            case .disconnected, .invalid: state = "DOWN"
            @unknown default: state = "DOWN"
            }
            result(["name": (manager?.protocolConfiguration as? NETunnelProviderProtocol)?.providerConfiguration?["tunnelName"] as? String ?? "deglitch",
                    "state": state, "rx": 0, "tx": 0, "handshake": 0])
        }
    }

    private func handleAutoConnectCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        if call.method == "capabilities" {
            // Do not advertise the native background supervisor merely because
            // the host plugin is installed. It is available only when the
            // signed Packet Tunnel extension is actually active and responds.
            loadManager { manager, error in
                if error == nil,
                   let session = manager?.connection as? NETunnelProviderSession,
                   session.status == .connected || session.status == .reasserting {
                    let request = try? JSONSerialization.data(withJSONObject: ["op": "capabilities"])
                    if let request {
                        do {
                            try session.sendProviderMessage(request) { response in
                                let object = response.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
                                let available = object?["ok"] as? Bool == true &&
                                    object?["nativeBackgroundSupervisor"] as? Bool == true
                                result(["platform": "darwin", "underlayProbe": true,
                                        "nativeBackgroundSupervisor": available,
                                        "routeMode": available
                                            ? "PacketTunnelProvider / Network.framework / shared Keychain"
                                            : "Network.framework foreground probes; Packet Tunnel extension not responding"])
                            }
                            return
                        } catch {
                            // Fall through to foreground-only capabilities.
                        }
                    }
                }
                result(["platform": "darwin", "underlayProbe": true,
                        "nativeBackgroundSupervisor": false,
                        "routeMode": "Network.framework foreground probes; Packet Tunnel extension not active"])
            }
            return
        }
        if call.method == "activeGatewayId" {
            result(UserDefaults(suiteName: "group.codexa.com.deGlitch")?.string(forKey: "deglitch.activeGatewayId"))
            return
        }
        if call.method == "setActiveGatewayId" {
            guard let args = call.arguments as? [String: Any],
                  let gatewayId = args["gatewayId"] as? String,
                  ["deglitch-client-04-v2", "deglitch-london-client-01", "deglitch-nyc-client-01"].contains(gatewayId) else {
                result(FlutterError(code: "INVALID_GATEWAY_ID", message: "Unknown DēGlitch gateway profile.", details: nil)); return
            }
            UserDefaults(suiteName: "group.codexa.com.deGlitch")?.set(gatewayId, forKey: "deglitch.activeGatewayId")
            result(nil)
            return
        }
        if call.method == "configureAutoConnect" {
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "INVALID_AUTOCONNECT_CONFIG", message: "Expected an Auto-connect configuration map.", details: nil)); return
            }
            loadManager { manager, error in
                if let error {
                    result(FlutterError(code: "PREFERENCES_LOAD_FAILED", message: error.localizedDescription, details: nil)); return
                }
                guard let session = manager?.connection as? NETunnelProviderSession,
                      session.status == .connected || session.status == .reasserting else {
                    result(FlutterError(code: "PACKET_TUNNEL_NOT_ACTIVE", message: "Start the DēGlitch Packet Tunnel before configuring its native supervisor.", details: nil)); return
                }
                let request = args.merging(["op": "configureAutoConnect"]) { _, new in new }
                do {
                    let payload = try JSONSerialization.data(withJSONObject: request)
                    try session.sendProviderMessage(payload) { response in
                        guard let response,
                              let object = try? JSONSerialization.jsonObject(with: response) as? [String: Any],
                              object["ok"] as? Bool == true else {
                            let message = response.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }?["error"] as? String
                            result(FlutterError(code: "AUTOCONNECT_CONFIG_FAILED", message: message ?? "Packet Tunnel extension rejected the Auto-connect policy.", details: nil)); return
                        }
                        result(object)
                    }
                } catch {
                    result(FlutterError(code: "AUTOCONNECT_MESSAGE_FAILED", message: error.localizedDescription, details: nil))
                }
            }
            return
        }
        guard call.method == "probeUnderlay",
              let args = call.arguments as? [String: Any],
              let host = args["host"] as? String else {
            result(FlutterMethodNotImplemented); return
        }
        let port = args["port"] as? Int ?? 51821
        let samples = args["samples"] as? Int ?? 10
        let timeoutMs = args["timeoutMs"] as? Int ?? 900
        guard Self.isIPv4(host), port == 51821, (3...20).contains(samples), (100...3000).contains(timeoutMs) else {
            result(FlutterError(code: "INVALID_PROBE_ARGUMENTS", message: "Only a published numeric IPv4 gateway on UDP 51821 is permitted.", details: nil)); return
        }

        loadManager { manager, error in
            if let error = error {
                result(FlutterError(code: "PREFERENCES_LOAD_FAILED", message: error.localizedDescription, details: nil)); return
            }
            if let session = manager?.connection as? NETunnelProviderSession,
               session.status == .connected || session.status == .reasserting {
                let request: [String: Any] = ["op": "probeUnderlay", "host": host,
                                              "port": port, "samples": samples,
                                              "timeoutMs": timeoutMs]
                do {
                    let data = try JSONSerialization.data(withJSONObject: request)
                    try session.sendProviderMessage(data) { response in
                        guard let response = response,
                              let object = try? JSONSerialization.jsonObject(with: response) as? [String: Any] else {
                            result(FlutterError(code: "PROVIDER_PROBE_FAILED", message: "Packet Tunnel extension returned no probe result.", details: nil)); return
                        }
                        result(object)
                    }
                } catch {
                    result(FlutterError(code: "PROVIDER_MESSAGE_FAILED", message: error.localizedDescription, details: nil))
                }
            } else {
                // With no DēGlitch tunnel active, the app's Network.framework
                // path is the device's ordinary network path. The path check
                // rejects a route that only exposes a tunnel/other interface.
                DispatchQueue.global(qos: .utility).async {
                    let measurement = UnderlayProbeClient.measure(host: host, port: port,
                                                                  samples: samples, timeoutMs: timeoutMs)
                    DispatchQueue.main.async { result(measurement) }
                }
            }
        }
    }

    private static func isIPv4(_ value: String) -> Bool {
        var address = in_addr()
        return value.withCString { inet_pton(AF_INET, $0, &address) == 1 }
    }
}

/// Small DGP1 UDP echo client. A `NWPath` must expose a physical interface;
/// an `.other`-only path is not certified as an independent underlay.
enum UnderlayProbeClient {
    static func measure(host: String, port: Int, samples: Int, timeoutMs: Int) -> [String: Any] {
        var rtts = [Double]()
        var selectedInterface: String? = nil
        var lastError: String? = nil
        for _ in 0..<samples {
            let nonce = [UInt8](repeating: 0, count: 16).enumerated().map { _, _ in UInt8.random(in: 0...255) }
            let packet = Data([0x44, 0x47, 0x50, 0x31] + nonce)
            let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: UInt16(port))!)
            let connection = NWConnection(to: endpoint, using: .udp)
            let queue = DispatchQueue(label: "com.deglitch.underlay.probe")
            let semaphore = DispatchSemaphore(value: 0)
            var sample: Double? = nil
            var errorText: String? = nil
            let start = DispatchTime.now().uptimeNanoseconds
            let timeout = DispatchWorkItem { errorText = "UDP echo timeout"; connection.cancel(); semaphore.signal() }
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    let path = connection.currentPath
                    let physical = path?.usesInterfaceType(.wifi) == true ||
                        path?.usesInterfaceType(.cellular) == true ||
                        path?.usesInterfaceType(.wiredEthernet) == true
                    guard physical else {
                        errorText = "No physical underlay path could be identified."
                        connection.cancel(); timeout.cancel(); semaphore.signal(); return
                    }
                    selectedInterface = path?.availableInterfaces.first(where: { $0.type == .wifi || $0.type == .cellular || $0.type == .wiredEthernet })?.name
                    connection.send(content: packet, completion: .contentProcessed { sendError in
                        if let sendError = sendError {
                            errorText = sendError.localizedDescription
                            connection.cancel(); timeout.cancel(); semaphore.signal(); return
                        }
                        connection.receiveMessage { content, _, _, receiveError in
                            if let receiveError = receiveError {
                                errorText = receiveError.localizedDescription
                            } else if let content = content, content == packet {
                                sample = Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000.0
                            } else {
                                errorText = "Echo response failed nonce validation."
                            }
                            timeout.cancel(); connection.cancel(); semaphore.signal()
                        }
                    })
                case .failed(let error):
                    errorText = error.localizedDescription
                    timeout.cancel(); connection.cancel(); semaphore.signal()
                case .cancelled:
                    break
                default:
                    break
                }
            }
            connection.start(queue: queue)
            queue.asyncAfter(deadline: .now() + .milliseconds(timeoutMs), execute: timeout)
            _ = semaphore.wait(timeout: .now() + .milliseconds(timeoutMs + 250))
            if let sample = sample { rtts.append(sample) }
            if let errorText = errorText { lastError = errorText }
        }
        return ["host": host, "port": port, "attempts": samples,
                "responses": rtts.count, "rttSamplesMs": rtts,
                "routeKind": selectedInterface == nil ? "unknown" : "underlay",
                "platform": "darwin", "interfaceName": selectedInterface ?? "",
                "error": rtts.isEmpty ? (lastError ?? "No valid UDP responses.") as Any : NSNull()]
    }
}
