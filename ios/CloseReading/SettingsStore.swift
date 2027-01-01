import Foundation
import Security

enum SettingsStore {
    private static let defaults = UserDefaults.standard
    private static let service = "com.zhenghaotian.closereading"
    private static let account = "ai_api_key"
    private static let legacyKey = "ai_api_key"

    static func load() -> AppSettings {
        migratePlaintextKeyIfNeeded()
        var settings = AppSettings()
        settings.aiBaseUrl = defaults.string(forKey: "ai_base_url") ?? ""
        settings.aiModel = defaults.string(forKey: "ai_model") ?? ""
        if let timeout = defaults.object(forKey: "ai_timeout") as? Double {
            settings.aiTimeout = timeout
        } else if let timeout = defaults.object(forKey: "ai_timeout") as? Int {
            settings.aiTimeout = Double(timeout)
        } else {
            settings.aiTimeout = 90
        }
        settings.aiMock = defaults.bool(forKey: "ai_mock")
        settings.dictOnlineEnabled = defaults.bool(forKey: "dict_online_enabled")
        settings.aiApiKey = readKeychain()
        return settings
    }

    static func save(_ settings: AppSettings) throws {
        try writeKeychain(settings.aiApiKey.trimmingCharacters(in: .whitespacesAndNewlines))
        defaults.set(settings.aiBaseUrl.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "ai_base_url")
        defaults.set(settings.aiModel.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "ai_model")
        defaults.set(settings.aiTimeout, forKey: "ai_timeout")
        defaults.set(settings.aiMock, forKey: "ai_mock")
        defaults.set(settings.dictOnlineEnabled, forKey: "dict_online_enabled")
        defaults.removeObject(forKey: legacyKey)
    }

    private static func migratePlaintextKeyIfNeeded() {
        guard let legacy = defaults.string(forKey: legacyKey), !legacy.isEmpty else {
            defaults.removeObject(forKey: legacyKey)
            return
        }
        if readKeychain().isEmpty {
            try? writeKeychain(legacy)
        }
        defaults.removeObject(forKey: legacyKey)
    }

    private static func readKeychain() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else {
            return ""
        }
        return String(data: data, encoding: .utf8) ?? ""
    }

    private static func writeKeychain(_ value: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        if value.isEmpty {
            return
        }
        var add = query
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(add as CFDictionary, nil)
        if status != errSecSuccess {
            throw NSError(domain: "CloseReadingKeychain", code: Int(status), userInfo: [
                NSLocalizedDescriptionKey: "API 密钥没有写入钥匙串。"
            ])
        }
    }
}
