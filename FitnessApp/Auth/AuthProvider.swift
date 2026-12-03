// Phase 2: Authentication - AuthProvider Protocol
// Provider-agnostic interface for authentication

import Foundation

public protocol AuthProvider: Sendable {
    /// Unique identifier for this provider
    var providerId: String { get }

    /// Human-readable name for UI
    var displayName: String { get }

    /// Request a 6-digit OTP code to be sent to the email
    /// - Parameter email: User's email address
    /// - Throws: AuthError if request fails
    func requestOTP(email: String) async throws

    /// Verify the OTP code and sign in
    /// - Parameters:
    ///   - email: User's email address
    ///   - code: 6-digit code received via email
    /// - Returns: Session if successful
    /// - Throws: AuthError if verification fails
    func verifyOTP(email: String, code: String) async throws -> AuthSession

    /// Sign out the current user
    /// - Throws: AuthError if sign out fails
    func signOut() async throws

    /// Get the current session if one exists
    /// - Returns: Current session or nil
    func currentSession() async -> AuthSession?

    /// Refresh the current session
    /// - Returns: Refreshed session or nil if refresh failed
    func refreshSession() async -> AuthSession?
}

/// Represents an authenticated session
public struct AuthSession: Sendable, Equatable {
    public let userId: String
    public let email: String
    public let accessToken: String
    public let refreshToken: String
    public let expiresAt: Date

    public var isExpired: Bool {
        Date() >= expiresAt
    }
}

/// Authentication errors
public enum AuthError: Error, LocalizedError, Equatable {
    case networkError(String)
    case invalidCredentials
    case invalidOTP
    case expiredOTP
    case otpSendRateLimited
    case userNotFound
    case sessionExpired
    case unknown(String)

    public var errorDescription: String? {
        switch self {
        case .networkError(let msg): return "Network error: \(msg)"
        case .invalidCredentials: return "Invalid email or password"
        case .invalidOTP: return "Invalid code. Please try again."
        case .expiredOTP: return "Code has expired. Request a new one."
        case .otpSendRateLimited: return "Too many requests. Please wait before requesting another code."
        case .userNotFound: return "No account found for this email"
        case .sessionExpired: return "Your session has expired. Please sign in again."
        case .unknown(let msg): return "Authentication error: \(msg)"
        }
    }
}

/// Result of authentication operations
public enum AuthResult {
    case success(AuthSession)
    case failure(AuthError)
}