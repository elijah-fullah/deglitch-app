// DēGlitch iOS/macOS Packet Tunnel Provider.
// Add this file and the companion files in this directory to the Xcode
// Network Extension target whose bundle ID is codexa.com.deGlitch.PacketTunnel.
import Foundation
import NetworkExtension
import Network
import WireGuardKit

private struct DgAutoConnectProfile {
    let id: String
    let name: String
    let probeHost: String
    let config: String
}

private struct DgProbeSummary {
    let id: String
    let score: Double
    let median: Double
    let p95: Double
    let variation: Double
    let nonResponsePercent: Double
    let responses: Int
    let attempts: Int
}

final class PacketTunnelProvider: NEPacketTunnelProvider {
    private let workQueue = DispatchQueue(label: "com.codexa.deglitch.packet-tunnel", qos: .utility)
    private var adapter: WireGuardAdapter?
    private var activeProfileId = ""
    private var activeProfileName = "DēGlitch"
    private var activeConfig = ""
    private var profiles: [DgAutoConnectProfile] = []
    private var policyEnabled = false
    private var activity = "general"
    private var preferLowLatency = true
    private var preferStability = true
    private var assessmentTimer: DispatchSourceTimer?
    private var assessing = false
    private var candidateId: String?
    private var candidateStreak = 0
    private var lastSwitchAt = Date.distantPast
    private let minimumImprovement = 0.20
    private let requiredStreak = 2
    private let minimumDwell: TimeInterval = 600
    private let assessmentInterval: TimeInterval = 180
    private let appGroup = "group.codexa.com.deGlitch"

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        guard let protocolConfig = (protocolConfiguration as? NETunnelProviderProtocol)?.providerConfiguration,
              let config = protocolConfig["wgQuickConfig"] as? String,
              let name = protocolConfig["tunnelName"] as? String,
              !config.isEmpty, !name.isEmpty else {
            completionHandler(Self.error("Missing WireGuard tunnel configuration."))
            return
        }
        do {
            let configuration = try TunnelConfiguration(fromWgQuickConfig: config, called: name)
            activeProfileName = name
            activeConfig = config
            if let appGroupDefaults = UserDefaults(suiteName: appGroup) {
                activeProfileId = appGroupDefaults.string(forKey: "deglitch.activeGatewayId") ?? ""
            }
            adapter = WireGuardAdapter(with: self) { level, message in
                NSLog("DēGlitch WireGuard [\(level)]: \(message)")
            }
            adapter?.start(tunnelConfiguration: configuration) { [weak self] error in
                guard let self else { completionHandler(Self.error("Packet Tunnel provider was released.")); return }
                if let error {
                    completionHandler(error)
                    return
                }
                self.loadSavedPolicyAndStartSupervisor()
                completionHandler(nil)
            }
        } catch {
            completionHandler(error)
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        stopAssessmentTimer()
        guard let adapter else { completionHandler(); return }
        adapter.stop { _ in completionHandler() }
    }

    override func handleAppMessage(_ messageData: Data, completionHandler: ((Data?) -> Void)? = nil) {
        guard let object = try? JSONSerialization.jsonObject(with: messageData) as? [String: Any],
              let operation = object["op"] as? String else {
            completionHandler?(Self.response(["ok": false, "error": "Invalid provider message."]))
            return
        }
        switch operation {
        case "capabilities":
            completionHandler?(Self.response(["ok": true,
                                                "nativeBackgroundSupervisor": true,
                                                "underlayProbe": true,
                                                "routeMode": "PacketTunnelProvider / Network.framework / shared Keychain"]))
        case "probeUnderlay":
            guard let host = object["host"] as? String,
                  let port = object["port"] as? Int,
                  let samples = object["samples"] as? Int,
                  let timeout = object["timeoutMs"] as? Int,
                  Self.isAllowedProbe(host: host, port: port), (3...20).contains(samples), (100...3000).contains(timeout) else {
                completionHandler?(Self.response(["ok": false, "error": "Probe target or bounds are not permitted."]))
                return
            }
            workQueue.async {
                var result = UnderlayProbeClient.measure(host: host, port: port, samples: samples, timeoutMs: timeout)
                result["ok"] = true
                completionHandler?(Self.response(result))
            }
        case "updateConfig":
            guard let config = object["wgQuickConfig"] as? String,
                  let name = object["tunnelName"] as? String,
                  !config.isEmpty, !name.isEmpty else {
                completionHandler?(Self.response(["ok": false, "error": "Missing replacement tunnel profile."]))
                return
            }
            do {
                let parsed = try TunnelConfiguration(fromWgQuickConfig: config, called: name)
                adapter?.update(tunnelConfiguration: parsed) { [weak self] error in
                    if let error {
                        completionHandler?(Self.response(["ok": false, "error": String(describing: error)]))
                    } else {
                        self?.activeProfileName = name
                        self?.activeConfig = config
                        if let activeId = UserDefaults(suiteName: self?.appGroup ?? "")?.string(forKey: "deglitch.activeGatewayId"),
                           Self.isAllowedProfileId(activeId) {
                            self?.activeProfileId = activeId
                        }
                        completionHandler?(Self.response(["ok": true]))
                    }
                }
            } catch {
                completionHandler?(Self.response(["ok": false, "error": error.localizedDescription]))
            }
        case "configureAutoConnect":
            do {
                try configureAutoConnect(object)
                completionHandler?(Self.response(["ok": true, "nativeBackgroundSupervisor": true]))
            } catch {
                completionHandler?(Self.response(["ok": false, "error": error.localizedDescription]))
            }
        case "activeGateway":
            completionHandler?(Self.response(["ok": true, "gatewayId": activeProfileId, "profileName": activeProfileName]))
        default:
            completionHandler?(Self.response(["ok": false, "error": "Unsupported provider operation."]))
        }
    }

    private func configureAutoConnect(_ object: [String: Any]) throws {
        if let activeGatewayId = object["activeGatewayId"] as? String,
           Self.isAllowedProfileId(activeGatewayId) {
            activeProfileId = activeGatewayId
            UserDefaults(suiteName: appGroup)?.set(activeGatewayId, forKey: "deglitch.activeGatewayId")
        }
        let enabled = object["enabled"] as? Bool ?? false
        let incoming = object["profiles"] as? [[String: Any]] ?? []
        guard !enabled || (incoming.count == 3 && incoming.count <= 3) else {
            throw Self.error("Auto-connect requires the three published DēGlitch gateway profiles.")
        }
        var normalized: [[String: Any]] = []
        for item in incoming {
            guard let id = item["id"] as? String,
                  let name = item["name"] as? String,
                  let endpointId = item["endpointId"] as? String,
                  let probeHost = item["probeHost"] as? String,
                  let config = item["config"] as? String,
                  Self.isAllowedProfile(id: id, endpointId: endpointId),
                  Self.isAllowedProbe(host: probeHost, port: 51821),
                  !config.isEmpty, config.utf8.count <= 100 * 1024 else {
                throw Self.error("Auto-connect profile failed DēGlitch catalogue validation.")
            }
            normalized.append(["id": id, "name": name, "endpointId": endpointId,
                               "probeHost": probeHost, "probePort": 51821, "config": config])
        }
        let stored: [String: Any] = [
            "enabled": enabled,
            "profiles": normalized,
            "activity": object["activity"] as? String ?? "general",
            "preferLowLatency": object["preferLowLatency"] as? Bool ?? true,
            "preferStability": object["preferStability"] as? Bool ?? true,
            "minimumImprovementRatio": 0.20,
            "requiredConsecutiveAssessments": 2,
            "minimumDwellSeconds": 600,
            "assessmentIntervalSeconds": 180,
        ]
        try SharedAutoConnectStore.shared.save(stored)
        applyPolicy(stored)
    }

    private func loadSavedPolicyAndStartSupervisor() {
        if let defaults = UserDefaults(suiteName: appGroup) {
            if let lastSwitch = defaults.object(forKey: "deglitch.autoConnect.lastSwitchAt") as? Date {
                lastSwitchAt = lastSwitch
            }
            candidateId = defaults.string(forKey: "deglitch.autoConnect.candidateId")
            candidateStreak = defaults.integer(forKey: "deglitch.autoConnect.candidateStreak")
        }
        guard let stored = SharedAutoConnectStore.shared.load() else { return }
        applyPolicy(stored)
    }

    private func applyPolicy(_ stored: [String: Any]) {
        policyEnabled = stored["enabled"] as? Bool ?? false
        activity = stored["activity"] as? String ?? "general"
        preferLowLatency = stored["preferLowLatency"] as? Bool ?? true
        preferStability = stored["preferStability"] as? Bool ?? true
        profiles = (stored["profiles"] as? [[String: Any]] ?? []).compactMap { item in
            guard let id = item["id"] as? String,
                  let name = item["name"] as? String,
                  let host = item["probeHost"] as? String,
                  let config = item["config"] as? String else { return nil }
            return DgAutoConnectProfile(id: id, name: name, probeHost: host, config: config)
        }
        if policyEnabled && profiles.count == 3 {
            startAssessmentTimer()
            workQueue.async { [weak self] in self?.assessAndPossiblySwitch() }
        } else {
            stopAssessmentTimer()
        }
    }

    private func startAssessmentTimer() {
        guard assessmentTimer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: workQueue)
        timer.schedule(deadline: .now() + assessmentInterval, repeating: assessmentInterval, leeway: .seconds(15))
        timer.setEventHandler { [weak self] in self?.assessAndPossiblySwitch() }
        assessmentTimer = timer
        timer.resume()
    }

    private func stopAssessmentTimer() {
        assessmentTimer?.cancel()
        assessmentTimer = nil
    }

    private func assessAndPossiblySwitch() {
        guard policyEnabled, !assessing, profiles.count == 3,
              !activeProfileId.isEmpty else { return }
        assessing = true
        defer { assessing = false }
        var summaries: [DgProbeSummary] = []
        for profile in profiles {
            let raw = UnderlayProbeClient.measure(host: profile.probeHost, port: 51821,
                                                  samples: 6, timeoutMs: 900)
            guard raw["routeKind"] as? String == "underlay",
                  let rtts = raw["rttSamplesMs"] as? [Double], rtts.count >= 4 else { continue }
            let sorted = rtts.sorted()
            let median = sorted[sorted.count / 2]
            let p95 = sorted[min(sorted.count - 1, Int(Double(sorted.count - 1) * 0.95).rounded(.up))]
            let deltas = zip(rtts.dropFirst(), rtts).map { abs($0 - $1) }
            let variation = deltas.isEmpty ? 0 : deltas.reduce(0, +) / Double(deltas.count)
            let nonResponse = 100.0 * Double(6 - rtts.count) / 6.0
            // Lower is better. This is a transparent edge-quality score, not throughput.
            let score = median + p95 * 0.4 + variation * (preferStability ? 0.8 : 0.4) +
                nonResponse * (preferStability ? 2.0 : 1.0) + (preferLowLatency ? 0 : median * 0.15)
            summaries.append(DgProbeSummary(id: profile.id, score: score, median: median, p95: p95,
                                            variation: variation, nonResponsePercent: nonResponse,
                                            responses: rtts.count, attempts: 6))
        }
        guard let candidate = summaries.min(by: { $0.score < $1.score }) else {
            resetCandidateStreak()
            return
        }
        let active = summaries.first(where: { $0.id == activeProfileId })
        if let active {
            if candidate.id == active.id {
                resetCandidateStreak()
                return
            }
            let improvement = (active.score - candidate.score) / active.score
            guard improvement >= minimumImprovement else {
                resetCandidateStreak()
                return
            }
        } else {
            // The active gateway failed to produce a comparable underlay
            // sample. This is not sufficient by itself to trigger a switch:
            // the same alternative must win repeated complete assessments and
            // the normal dwell must elapse. A missing probe may be a transient
            // routing/firewall issue rather than a dead VPN tunnel.
            guard candidate.responses >= 4 else {
                resetCandidateStreak()
                return
            }
        }
        if candidateId == candidate.id { candidateStreak += 1 }
        else { candidateId = candidate.id; candidateStreak = 1 }
        UserDefaults(suiteName: appGroup)?.set(candidateId, forKey: "deglitch.autoConnect.candidateId")
        UserDefaults(suiteName: appGroup)?.set(candidateStreak, forKey: "deglitch.autoConnect.candidateStreak")
        guard candidateStreak >= requiredStreak,
              Date().timeIntervalSince(lastSwitchAt) >= minimumDwell,
              let profile = profiles.first(where: { $0.id == candidate.id }) else { return }
        do {
            let config = try TunnelConfiguration(fromWgQuickConfig: profile.config, called: profile.name)
            adapter?.update(tunnelConfiguration: config) { [weak self] error in
                guard let self else { return }
                self.workQueue.async {
                    if error == nil {
                        self.activeProfileId = profile.id
                        self.activeProfileName = profile.name
                        self.activeConfig = profile.config
                        self.lastSwitchAt = Date()
                        self.resetCandidateStreak()
                        let defaults = UserDefaults(suiteName: self.appGroup)
                        defaults?.set(profile.id, forKey: "deglitch.activeGatewayId")
                        defaults?.set(self.lastSwitchAt, forKey: "deglitch.autoConnect.lastSwitchAt")
                        NSLog("DēGlitch Auto-connect switched to %@ after independent underlay comparison.", profile.name)
                    } else {
                        // Best-effort rollback: retain the previous known-good
                        // profile if the provider reports a failed reconfigure.
                        let previousId = self.activeProfileId
                        let previousName = self.activeProfileName
                        let previousConfig = self.activeConfig
                        if !previousConfig.isEmpty,
                           let rollback = try? TunnelConfiguration(fromWgQuickConfig: previousConfig, called: previousName) {
                            self.adapter?.update(tunnelConfiguration: rollback) { rollbackError in
                                if let rollbackError {
                                    NSLog("DēGlitch Auto-connect rollback failed: %@", String(describing: rollbackError))
                                } else {
                                    self.activeProfileId = previousId
                                    self.activeProfileName = previousName
                                    NSLog("DēGlitch Auto-connect restored the previous profile %@ after switch failure.", previousName)
                                }
                            }
                        }
                        NSLog("DēGlitch Auto-connect switch failed; previous profile rollback requested: %@", String(describing: error))
                    }
                }
            }
        } catch {
            NSLog("DēGlitch Auto-connect could not parse candidate profile: %@", error.localizedDescription)
        }
    }

    private func resetCandidateStreak() {
        candidateId = nil
        candidateStreak = 0
        let defaults = UserDefaults(suiteName: appGroup)
        defaults?.removeObject(forKey: "deglitch.autoConnect.candidateId")
        defaults?.removeObject(forKey: "deglitch.autoConnect.candidateStreak")
    }

    private static func isAllowedProbe(host: String, port: Int) -> Bool {
        port == 51821 && ["143.198.198.246", "144.126.237.195", "167.71.92.239"].contains(host)
    }

    private static func isAllowedProfile(id: String, endpointId: String) -> Bool {
        let allowed: [String: String] = [
            "deglitch-client-04-v2": "sg-do-01",
            "deglitch-london-client-01": "uk-lon-01",
            "deglitch-nyc-client-01": "us-nyc-01",
        ]
        return allowed[id] == endpointId
    }

    private static func isAllowedProfileId(_ id: String) -> Bool {
        ["deglitch-client-04-v2", "deglitch-london-client-01", "deglitch-nyc-client-01"].contains(id)
    }

    private static func response(_ object: [String: Any]) -> Data? {
        try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    private static func error(_ message: String) -> NSError {
        NSError(domain: "DēGlitchPacketTunnel", code: 1,
                userInfo: [NSLocalizedDescriptionKey: message])
    }
}
