import SwiftUI
import SwiftData

// MARK: - Undo Item
public struct UndoAction: Identifiable {
    public let id = UUID()
    public let message: String
    public let undoBlock: () -> Void
    public let createdAt = Date()
    
    public init(message: String, undoBlock: @escaping () -> Void) {
        self.message = message
        self.undoBlock = undoBlock
    }
}

// MARK: - App Feedback & Undo Service
@MainActor
public final class AppFeedbackService: ObservableObject {
    public static let shared = AppFeedbackService()
    
    @Published public var errorMessage: String? = nil
    @Published public var activeUndoAction: UndoAction? = nil
    @Published public var successMessage: String? = nil
    
    private var undoTimer: Task<Void, Never>? = nil
    private var errorTimer: Task<Void, Never>? = nil
    private var successTimer: Task<Void, Never>? = nil
    
    private init() {}
    
    public func showError(_ message: String) {
        errorMessage = message
        HapticFeedbackManager.shared.error()
        errorTimer?.cancel()
        errorTimer = Task {
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            if !Task.isCancelled {
                self.errorMessage = nil
            }
        }
    }
    
    public func showSuccess(_ message: String) {
        successMessage = message
        HapticFeedbackManager.shared.success()
        successTimer?.cancel()
        successTimer = Task {
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            if !Task.isCancelled {
                self.successMessage = nil
            }
        }
    }
    
    public func showUndo(_ message: String, action: @escaping () -> Void) {
        activeUndoAction = UndoAction(message: message, undoBlock: action)
        HapticFeedbackManager.shared.mediumImpact()
        undoTimer?.cancel()
        undoTimer = Task {
            try? await Task.sleep(nanoseconds: 7_000_000_000)
            if !Task.isCancelled {
                self.activeUndoAction = nil
            }
        }
    }
    
    public func performUndo() {
        guard let action = activeUndoAction else { return }
        action.undoBlock()
        activeUndoAction = nil
        HapticFeedbackManager.shared.success()
        showSuccess("Action undone")
    }
    
    public func dismissUndo() {
        activeUndoAction = nil
    }
    
    public func dismissError() {
        errorMessage = nil
    }
}

// MARK: - SwiftData Safe Save Extension
extension ModelContext {
    @discardableResult
    public func safeSave(actionDescription: String = "saving changes") -> Bool {
        do {
            try self.save()
            return true
        } catch {
            print("[ModelContext] Error \(actionDescription): \(error)")
            Task { @MainActor in
                AppFeedbackService.shared.showError("Could not save: \(error.localizedDescription)")
            }
            return false
        }
    }
}

// MARK: - Floating Feedback Banner View
public struct FloatingFeedbackBannerView: View {
    @ObservedObject private var feedback = AppFeedbackService.shared
    
    public init() {}
    
    private var hasVisibleBanner: Bool {
        feedback.errorMessage != nil || feedback.activeUndoAction != nil || feedback.successMessage != nil
    }
    
    public var body: some View {
        VStack {
            if hasVisibleBanner {
                VStack(spacing: 8) {
                    // Error Banner
                    if let error = feedback.errorMessage {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Color.red)
                                .font(.system(size: 16, weight: .bold))
                            Text(error)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                            Spacer()
                            Button {
                                feedback.dismissError()
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(Color.white.opacity(0.6))
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(red: 0.2, green: 0.05, blue: 0.05), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red.opacity(0.4), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.3), radius: 8, y: 4)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    
                    // Undo Banner
                    if let undo = feedback.activeUndoAction {
                        HStack(spacing: 12) {
                            Image(systemName: "arrow.uturn.backward.circle.fill")
                                .foregroundStyle(Color.orange)
                                .font(.system(size: 18, weight: .bold))
                            Text(undo.message)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Spacer()
                            Button("Undo") {
                                feedback.performUndo()
                            }
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Color.orange, in: Capsule())
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(red: 0.12, green: 0.12, blue: 0.14), in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.orange.opacity(0.4), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.4), radius: 10, y: 4)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    
                    // Success Banner
                    if let success = feedback.successMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.green)
                                .font(.system(size: 15, weight: .bold))
                            Text(success)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(red: 0.05, green: 0.18, blue: 0.08), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.green.opacity(0.4), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.3), radius: 8, y: 4)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .padding(.top, 54)
            }
            Spacer()
        }
        .allowsHitTesting(hasVisibleBanner)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: feedback.errorMessage)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: feedback.activeUndoAction?.id)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: feedback.successMessage)
    }
}
