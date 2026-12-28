// SPDX-License-Identifier: MIT
// Parser adapted from WireGuard/wireguard-apple's TunnelConfiguration+WgQuickConfig.swift.
// Copyright © 2018-2023 WireGuard LLC. All Rights Reserved.
import Foundation
import WireGuardKit

private extension String {
    func dgSplitList() -> [String] {
        split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    }
}

extension TunnelConfiguration {
    enum DgParseError: Error {
        case invalidLine(String)
        case missingInterface
        case invalidPrivateKey
        case invalidPublicKey
        case invalidAddress(String)
        case invalidAllowedIp(String)
        case invalidEndpoint(String)
        case invalidDns(String)
        case invalidPreSharedKey
        case invalidListenPort
        case invalidMtu
        case invalidKeepalive
        case duplicateKey(String)
        case unsupportedKey(String)
    }

    convenience init(fromWgQuickConfig text: String, called name: String? = nil) throws {
        enum Section: Equatable { case none, interface, peer }
        var section: Section = .none
        var interface: InterfaceConfiguration?
        var peers: [PeerConfiguration] = []
        var values: [String: String] = [:]

        func finishSection() throws {
            switch section {
            case .none: break
            case .interface:
                guard interface == nil else { throw DgParseError.invalidLine("multiple Interface sections") }
                guard let raw = values["privatekey"], let key = PrivateKey(base64Key: raw) else {
                    throw DgParseError.invalidPrivateKey
                }
                var config = InterfaceConfiguration(privateKey: key)
                if let rawPort = values["listenport"] {
                    guard let port = UInt16(rawPort) else { throw DgParseError.invalidListenPort }
                    config.listenPort = port
                }
                if let rawMtu = values["mtu"] {
                    guard let mtu = UInt16(rawMtu) else { throw DgParseError.invalidMtu }
                    config.mtu = mtu
                }
                if let rawAddresses = values["address"] {
                    for item in rawAddresses.dgSplitList() {
                        guard let address = IPAddressRange(from: item) else { throw DgParseError.invalidAddress(item) }
                        config.addresses.append(address)
                    }
                }
                if let rawDns = values["dns"] {
                    for item in rawDns.dgSplitList() {
                        if let server = DNSServer(from: item) { config.dns.append(server) }
                        else { config.dnsSearch.append(item) }
                    }
                }
                interface = config
            case .peer:
                guard let rawPublic = values["publickey"], let publicKey = PublicKey(base64Key: rawPublic) else {
                    throw DgParseError.invalidPublicKey
                }
                var peer = PeerConfiguration(publicKey: publicKey)
                if let raw = values["presharedkey"] {
                    guard let key = PreSharedKey(base64Key: raw) else { throw DgParseError.invalidPreSharedKey }
                    peer.preSharedKey = key
                }
                if let rawAllowed = values["allowedips"] {
                    for item in rawAllowed.dgSplitList() {
                        guard let allowed = IPAddressRange(from: item) else { throw DgParseError.invalidAllowedIp(item) }
                        peer.allowedIPs.append(allowed)
                    }
                }
                if let rawEndpoint = values["endpoint"] {
                    guard let endpoint = Endpoint(from: rawEndpoint) else { throw DgParseError.invalidEndpoint(rawEndpoint) }
                    peer.endpoint = endpoint
                }
                if let rawKeepalive = values["persistentkeepalive"] {
                    guard let keepalive = UInt16(rawKeepalive) else { throw DgParseError.invalidKeepalive }
                    peer.persistentKeepAlive = keepalive
                }
                peers.append(peer)
            }
            values.removeAll(keepingCapacity: true)
        }

        for rawLine in text.split(whereSeparator: \.isNewline) {
            let content = rawLine.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
            let line = content.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            if line.caseInsensitiveCompare("[Interface]") == .orderedSame {
                try finishSection()
                section = .interface
                continue
            }
            if line.caseInsensitiveCompare("[Peer]") == .orderedSame {
                try finishSection()
                section = .peer
                continue
            }
            guard let equal = line.firstIndex(of: "=") else { throw DgParseError.invalidLine(line) }
            guard section != .none else { throw DgParseError.invalidLine(line) }
            let key = line[..<equal].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let value = line[line.index(after: equal)...].trimmingCharacters(in: .whitespacesAndNewlines)
            let allowed: Set<String> = section == .interface
                ? ["privatekey", "listenport", "address", "dns", "mtu"]
                : ["publickey", "presharedkey", "allowedips", "endpoint", "persistentkeepalive"]
            guard allowed.contains(key) else { throw DgParseError.unsupportedKey(key) }
            if let old = values[key] {
                if ["address", "dns", "allowedips"].contains(key) { values[key] = old + "," + value }
                else { throw DgParseError.duplicateKey(key) }
            } else {
                values[key] = value
            }
        }
        try finishSection()
        guard let interface else { throw DgParseError.missingInterface }
        self.init(name: name, interface: interface, peers: peers)
    }
}
