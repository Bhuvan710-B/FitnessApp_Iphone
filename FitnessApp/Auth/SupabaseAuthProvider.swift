// Phase 2: Authentication - SupabaseAuthProvider Implementation
// Uses supabase-swift package for email OTP authentication

import Foundation
import Supabase

public final class SupabaseAuthProvider: AuthProvider, @unchecked Sendable {
    public let providerId = "email"
    public let displayName = "Email"

    private let client: SupabaseClient
    private let keychainService = KeychainService()

    public init(supabaseUrl: String, supabaseAnonKey: String) {
        self.client = SupabaseClient(
            supabaseURL: URL(string: supabaseUrl)!,
            supabaseKey: supabaseAnonKey
        )
    }

    // MARK: - AuthProvider Protocol

    public func requestOTP(email: String) async throws {
        do {
            try await client.auth.signInWithOTP(
                email: email,
                shouldCreateUser: true
            )
        } catch let error as AuthError {
            throw mapError(error)
        } catch {
            throw AuthError.networkError(error.localizedDescription)
        }
    }

    public func verifyOTP(email: String, code: String) async throws -> AuthSession {
        do {
            let session = try await client.auth.verifyOTP(
                email: email,
                token: code,
                type: .email
            )

            let authSession = AuthSession(
                userId: session.user.id.uuidString,
                email: session.user.email ?? email,
                accessToken: session.accessToken,
                refreshToken: session.refreshToken,
                expiresAt: Date(timeIntervalSince1970: session.expiresAt)
            )

            // Store in keychain for persistence
            try keychainService.storeSession(authSession)

            return authSession
        } catch let error as AuthError {
            throw mapError(error)
        } catch {
            throw AuthError.networkError(error.localizedDescription)
        }
    }

    public func signOut() async throws {
        do {
            try await client.auth.signOut()
            try keychainService.clearSession()
        } catch {
            throw AuthError.networkError(error.localizedDescription)
        }
    }

    public func currentSession() async -> AuthSession? {
        // First check keychain for persisted session
        if let stored = try? keychainService.retrieveSession(),
           !stored.isExpired {
            return stored
        }

        // Try to get from Supabase client
        do {
            let session = try await client.auth.session
            return AuthSession(
                userId: session.user.id.uuidString,
                email: session.user.email ?? "",
                accessToken: session.accessToken,
                refreshToken: session.refreshToken,
                expiresAt: Date(timeIntervalSince1970: session.expiresAt)
            )
        } catch {
            return nil
        }
    }

    public func refreshSession() async -> AuthSession? {
        do {
            let session = try await client.auth.refreshSession()
            let authSession = AuthSession(
                userId: session.user.id.uuidString,
                email: session.user.email ?? "",
                accessToken: session.accessToken,
                refreshToken: session.refreshToken,
                expiresAt: Date(timeIntervalSince1970: session.expiresAt)
            )
            try keychainService.storeSession(authSession)
            return authSession
        } catch {
            // Refresh failed - clear stored session
            try? keychainService.clearSession()
            return nil
        }
    }

    // MARK: - Error Mapping

    private func mapError(_ error: Error) -> AuthError {
        let message = error.localizedDescription.lowercased()

        if message.contains("invalid") && message.contains("otp") {
            return .invalidOTP
        } else if message.contains("expired") && message.contains("otp") {
            return .expiredOTP
        } else if message.contains("rate") || message.contains("too many") {
            return .otpSendRateLimited
        } else if message.contains("not found") || message.contains("user") && message.contains("exist") {
            return .userNotFound
        } else if message.contains("network") || message.contains("connection") {
            return .networkError(message)
        } else if message.contains("session") && message.contains("expired") {
            return .sessionExpired
        }

        return .unknown(message)
    }
}

// MARK: - Keychain Service for Secure Session Storage

private actor KeychainService {
    private let service = "com.titan.fitness.auth"
    private let account = "supabase_session"

    func storeSession(_ session: AuthSession) throws {
        let data = try JSONEncoder().encode(session)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        // Delete existing
        SecItemDelete(query as CFDictionary)

        // Add new
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw AuthError.unknown("Failed to store session: \(status)")
        }
    }

    func retrieveSession() throws -> AuthSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess,
              let data = result as? Data else {
            throw AuthError.unknown("Failed to retrieve session: \(status)")
        }

        return try JSONDecoder().decode(AuthSession.self, from: data)
    }

    func clearSession() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AuthError.unknown("Failed to clear session: \(status)")
        }
    }
}