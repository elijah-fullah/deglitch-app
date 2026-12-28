// Shared native Auto-connect policy storage for the iOS/macOS Packet Tunnel.
// VPN profiles are stored only in the shared Keychain access group, never in
// ordinary UserDefaults or the DēGlitch control plane.
import Foundation
import Security

final class SharedAutoConnectStore {
    static let shared = SharedAutoConnectStore()

    private let service = "com.codexa.deglitch.autoconnect.v1"
    private let account = "best-available-server-policy"

    private var accessGroup: String? {
        Bundle.main.object(forInfoDictionaryKey: "DgSharedKeychainAccessGroup") as? String
    }

    func load() -> [String: Any]? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        if let accessGroup, !accessGroup.isEmpty {
            query[kSecAttrAccessGroup as String] = accessGroup
        }
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return value
    }

    func save(_ value: [String: Any]) throws {
        let data = try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        if let accessGroup, !accessGroup.isEmpty {
            query[kSecAttrAccessGroup as String] = accessGroup
        }
        SecItemDelete(query as CFDictionary)
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw NSError(domain: "DēGlitchAutoConnectKeychain", code: Int(status),
                          userInfo: [NSLocalizedDescriptionKey: "Unable to store native Auto-connect policy in the shared Keychain (status \(status))."])
        }
    }
}
