import Foundation
import Security

enum Token {
    static func query(_ address: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: (Bundle.main.bundleIdentifier ?? "NodLight") + ".Nod.Test",
         kSecAttrAccount as String: address]
    }
    static func read(_ address: String) -> String? {
        var q = query(address)
        q[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess,
              let bytes = item as? Data else { return nil }
        return String(data: bytes, encoding: .utf8)
    }
    static func save(_ token: String, for address: String) -> Bool {
        let q = query(address)
        let fields: [String: Any] = [
            kSecValueData as String: Data(token.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let status = SecItemAdd(q.merging(fields) { _, new in new } as CFDictionary, nil)
        if status == errSecDuplicateItem {
            return SecItemUpdate(q as CFDictionary, fields as CFDictionary) == errSecSuccess
        }
        return status == errSecSuccess
    }
    static func remove(_ address: String) -> Bool {
        let status = SecItemDelete(query(address) as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}
