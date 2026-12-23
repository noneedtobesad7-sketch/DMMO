import Foundation
import Security

struct SavedDMMAccount: Codable, Equatable {
    var loginID: String
    var password: String
    var savedAt: Date
}

/// 仅将用户主动保存的 DMM 登录信息放进本机 Keychain，DeviceOnly，不进入
/// UserDefaults、日志或网络请求；登录仍由 DMM 官方页面完成。
enum AccountVault {
    private static let service = "com.noneedtobesad7.dmmo.saved-account"
    private static let account = "dmm"
    static let lifetime: TimeInterval = 7 * 24 * 60 * 60

    static func load() -> SavedDMMAccount? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let account = try? JSONDecoder().decode(SavedDMMAccount.self, from: data)
        else { return nil }
        guard Date().timeIntervalSince(account.savedAt) < lifetime else {
            delete()
            return nil
        }
        return account
    }

    @discardableResult
    static func save(loginID: String, password: String) -> Bool {
        let trimmedID = loginID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedID.isEmpty, !password.isEmpty,
              let data = try? JSONEncoder().encode(SavedDMMAccount(loginID: trimmedID, password: password, savedAt: Date()))
        else { return false }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
    }

    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
