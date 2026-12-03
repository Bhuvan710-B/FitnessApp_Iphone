// Phase 2: Authentication - AuthService Coordinator
// Central authentication manager with state machine

import Foundation
import Combine

@MainActor
public final class AuthService: ObservableObject {
    // MARK: - Published State

    @Published public private(set) var state: AuthState = .unauthenticated
    @Published public private(set) var currentUser: AuthUser?
    @Published public private(set) var authError: AuthError?

    // MARK: - Types

    public enum AuthState: Equatable {
        case unauthenticated
        case sendingCode(email: String)
        case verifyingCode(email: String)
        case authenticated(AuthUser)
        case signedOut
        case authError(AuthError)

        public static func == (lhs: AuthState, rhs: AuthState) -> Bool {
            switch (lhs, rhs) {
            case (.unauthenticated, .unauthenticated): return true
            case (.sendingCode(let lhsEmail), .sendingCode(let rhsEmail)): return lhsEmail == rhsEmail
            case (.verifyingCode(let lhsEmail), .verifyingCode(let rhsEmail)): return lhsEmail == rhsEmail
            case (.authenticated(let lhsUser), .authenticated(let rhsUser)): return lhsUser == rhsUser
            case (.signedOut, .signedOut): return true
            case (.authError(let lhsError), .authError(let rhsError)): return lhsError == rhsError
            default: return false
            }
        }
    }

    public struct AuthUser: Equatable, Sendable {
        public let id: String
        public let email: String
        public let displayName: String?
        public let createdAt: Date?

        public var initials: String {
            let name = displayName ?? email
            return String(name.prefix(2)).uppercased()
        }
    }

    // MARK: - Properties

    private let provider: AuthProvider
    private var sessionRefreshTimer: Timer?
    private let sessionRefreshInterval: TimeInterval = 30 * 60 // 30 minutes

    // MARK: - Initialization

    public init(provider: AuthProvider) {
        self.provider = provider
        Task { await restoreSession() }
    }

    // MARK: - Public Methods

    /// Request a 6-digit OTP code
    public func requestOTP(email: String) async {
        guard isValidEmail(email) else {
            state = .authError(.invalidCredentials)
            return
        }

        state = .sendingCode(email: email)
        authError = nil

        do {
            try await provider.requestOTP(email: email)
            state = .verifyingCode(email: email)
        } catch let authError as AuthError {
            state = .authError(authError)
            authError = authError
        } catch {
            let authError = AuthError.networkError(authError.localizedDescription)
            state = .authError(authError)
            authError = authError
        }
    }

    /// Verify the OTP code and sign in
    public func verifyOTP(email: String, code: String) async {
        guard code.count == 6, code.allSatisfy({ $0.isNumber }) else {
            state = .authError(.invalidOTP)
            return
        }

        state = .verifyingCode(email: email)
        authError = nil

        do {
            let session = try await provider.verifyOTP(email: email, code: code)
            let user = AuthUser(
                id: session.userId,
                email: session.email,
                displayName: nil, // Could fetch from profiles table
                createdAt: nil
            )
            currentUser = user
            state = .authenticated(user)
            startSessionRefresh()
        } catch let authError as AuthError {
            state = .authError(authError)
            authError = authError
        } catch {
            let authError = AuthError.networkError(authError.localizedDescription)
            state = .authError(authError)
            authError = authError
        }
    }

    /// Sign out the current user
    public func signOut() async {
        do {
            try await provider.signOut()
            currentUser = nil
            state = .signedOut
            stopSessionRefresh()
        } catch {
            // Even if sign out fails remotely, clear local state
            currentUser = nil
            state = .signedOut
            stopSessionRefresh()
        }
    }

    /// Delete the current user's account
    /// - Parameter password: Optional password for re-authentication
    public func deleteAccount(password: String? = nil) async throws {
        guard case .authenticated(let user) = state else {
            throw AuthError.sessionExpired
        }

        // Call the edge function
        let supabaseUrl = ProcessInfo.processInfo.environment["SUPABASE_URL"] ?? ""
        let anonKey = ProcessInfo.processInfo.environment["SUPABASE_ANON_KEY"] ?? ""

        guard let url = URL(string: "\(supabaseUrl)/functions/v1/delete-account") else {
            throw AuthError.unknown("Invalid Supabase URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "apikey")

        // Get current session for auth
        if let session = await provider.currentSession() {
            request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        }

        request.httpBody = try JSONEncoder().encode([
            "confirm": true,
            "password": password ?? ""
        ])

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw AuthError.unknown("Failed to delete account")
        }

        // Clear local state
        currentUser = nil
        state = .unauthenticated
        stopSessionRefresh()
    }

    /// Restore session from keychain on app launch
    public func restoreSession() async {
        if let session = await provider.currentSession() {
            // Verify session is still valid by refreshing
            if let refreshed = await provider.refreshSession() {
                let user = AuthUser(
                    id: refreshed.userId,
                    email: refreshed.email,
                    displayName: nil,
                    createdAt: nil
                )
                currentUser = user
                state = .authenticated(user)
                startSessionRefresh()
            } else {
                // Session expired, clear and stay unauthenticated
                try? await provider.signOut()
                state = .unauthenticated
            }
        } else {
            state = .unauthenticated
        }
    }

    /// Check if currently authenticated
    public var isAuthenticated: Bool {
        if case .authenticated = state { return true }
        return false
    }

    /// Get current user ID
    public var userId: String? {
        currentUser?.id
    }

    // MARK: - Private Methods

    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        let predicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return predicate.evaluate(with: email)
    }

    private func startSessionRefresh() {
        stopSessionRefresh()
        sessionRefreshTimer = Timer.scheduledTimer(withTimeInterval: sessionRefreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshSessionIfNeeded()
            }
        }
    }

    private func stopSessionRefresh() {
        sessionRefreshTimer?.invalidate()
        sessionRefreshTimer = nil
    }

    private func refreshSessionIfNeeded() async {
        guard isAuthenticated else { return }
        if let _ = await provider.refreshSession() {
            // Session refreshed successfully
        } else {
            // Refresh failed - session expired
            await signOut()
            state = .authError(.sessionExpired)
        }
    }
}

// MARK: - Convenience Extensions

extension AuthService {
    /// Quick sign in flow for UI
    public func signInWithEmail(_ email: String) async {
        await requestOTP(email: email)
    }

    /// Quick verify flow for UI
    public func verifyCode(_ code: String, for email: String) async {
        await verifyOTP(email: email, code: code)
    }
}