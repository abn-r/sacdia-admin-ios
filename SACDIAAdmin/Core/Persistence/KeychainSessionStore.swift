import Foundation
import Security

struct RefreshCredential: Equatable, Sendable {
    let rawValue: String
}

protocol SessionCredentialStore: Sendable {
    func load() async throws -> RefreshCredential?
    func save(_ credential: RefreshCredential) async throws
    func delete() async throws
}

enum KeychainSessionStoreError: Error, Equatable, Sendable {
    case invalidCredentialData
    case operationFailed(OSStatus)
}

actor KeychainSessionStore: SessionCredentialStore {
    private let service: String
    private let account: String

    init(service: String = "com.sacdia.admin.session", account: String = "admin-refresh") {
        self.service = service
        self.account = account
    }

    func load() async throws -> RefreshCredential? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        switch status {
        case errSecSuccess:
            guard let data = result as? Data,
                  let value = String(data: data, encoding: .utf8),
                  !value.isEmpty else {
                throw KeychainSessionStoreError.invalidCredentialData
            }
            return RefreshCredential(rawValue: value)
        case errSecItemNotFound:
            return nil
        default:
            throw KeychainSessionStoreError.operationFailed(status)
        }
    }

    func save(_ credential: RefreshCredential) async throws {
        guard !credential.rawValue.isEmpty else {
            throw KeychainSessionStoreError.invalidCredentialData
        }

        let data = Data(credential.rawValue.utf8)
        let updateStatus = SecItemUpdate(
            baseQuery as CFDictionary,
            [kSecValueData as String: data] as CFDictionary
        )

        switch updateStatus {
        case errSecSuccess:
            return
        case errSecItemNotFound:
            var attributes = baseQuery
            attributes[kSecValueData as String] = data
            attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

            let addStatus = SecItemAdd(attributes as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw KeychainSessionStoreError.operationFailed(addStatus)
            }
        default:
            throw KeychainSessionStoreError.operationFailed(updateStatus)
        }
    }

    func delete() async throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainSessionStoreError.operationFailed(status)
        }
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}
