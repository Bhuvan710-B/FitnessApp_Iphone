//
//  AccountProfileSheet.swift
//  FitnessApp
//
//  Generated for Supabase integration with Sign in with Apple support
//

import SwiftUI
import Supabase
import AuthenticationServices

// MARK: - Account Profile View
@MainActor
struct AccountProfileSheet: View {

    // MARK: - Environment
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    // MARK: - State
    @State private var isSignedInWithApple: Bool = false
    @State private var showSignInWithApple: Bool = false
    @State private var isShowingDeleteAccount: Bool = false
    @State private var showSyncStatus: Bool = false
    @State private var isLoading: Bool = false
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""

    // Sync state
    @State private var syncStatus: SyncStatus = .offline
    @State private var lastSyncedAt: Date = Date.distantPast
    @State private var syncVersion: Int = 1

    // MARK: - Dependencies
    @StateObject private var supabaseSyncService: SupabaseSyncService

    // MARK: - Initialization
    init(supabaseUrl: String, supabaseKey: String, modelContainer: ModelContainer) {
        let service = SupabaseSyncService(
            supabaseUrl: supabaseUrl,
            supabaseKey: supabaseKey,
            modelContainer: modelContainer
        )
        _supabaseSyncService = StateObject(wrappedValue: service)
    }

    // MARK: - Body
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Account")) {
                    accountSection
                }

                Section(header: Text("Sync & Data")) {
                    syncSection
                }

                Section {
                    deleteAccountSection
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
            .onChange(of: scenePhase) { _, newPhase in
                handleScenePhase(newPhase)
            }
        }
    }

    // MARK: - Account Section
    private var accountSection: some View {
        Section {
            HStack {
                if isSignedInWithApple {
                    Label("Signed in with Apple", systemImage: "apple.logo")
                        .foregroundColor(.primary)
                } else {
                    Label("Not signed in", systemImage: "apple.logo.slash")
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                } else {
                    Button {
                        showSignInWithApple = true
                    } label: {
                        HStack {
                            Image(systemName: "apple.logo")
                            Text("Sign in with Apple")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }

            if isSignedInWithApple {
                HStack {
                    Label("User ID:", systemImage: "network")
                    Text(supabaseSyncService.supabase.auth.currentUser?.id.uuidString ?? "unknown")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    // MARK: - Sync Section
    private var syncSection: some View {
        Section {
            HStack {
                Label("Sync Status:", systemImage: "icloud.and.arrow.down")

                Spacer()

                HStack(alignment: .center, spacing: 4) {
                    Image(systemName: syncStatus.iconName)
                        .foregroundColor(.primary)

                    Text(syncStatus.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if isSignedInWithApple {
                HStack {
                    Label("Last synced:", systemImage: "clock")

                    if lastSyncedAt == Date.distantPast {
                        Text("Never")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text(formattedDate(lastSyncedAt))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Button(action: {
                    Task { @MainActor in
                        await supabaseSyncService.sync()
                    }
                }) {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Sync Now")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(6)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(6)
                }
            }
        }
    }

    // MARK: - Delete Account Section
    private var deleteAccountSection: some View {
        Section {
            Button(role: .destructive) {
                isShowingDeleteAccount = true
            } label: {
                HStack {
                    Image(systemName: "trash")
                    Text("Delete Account")
                        .foregroundColor(.red)
                }
            }
            .confirmationDialog(
                "Delete Account",
                isPresented: $isShowingDeleteAccount,
                titleVisibility: .visible
            ) {
                Button("Delete Account", role: .destructive) {
                    Task { @MainActor in
                        await supabaseSyncService.deleteAccount(confirm: true)
                        dismiss()
                    }
                }

                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will permanently delete your account and all associated data (workouts, nutrition, pantry items, ghost races). This action cannot be undone.")
            }
        }
    }

    // MARK: - Methods

    private func handleScenePhase(_ phase: ScenePhase) {
        Task { @MainActor in
            if phase == .active {
                // Check auth state on app foreground
                let user = supabaseSyncService.supabase.auth.currentUser
                if user != nil && !isSignedInWithApple {
                    isSignedInWithApple = true
                    await syncAfterSignIn()
                }

                // Begin background sync after user activity
                supabaseSyncService.beginBackgroundSync(afterDelay: 3.0)
            }
        }
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.string(from: date, to: Date())
    }

    private func syncAfterSignIn() async {
        isLoading = true
        defer { isLoading = false }

        do {
            // Fetch any pending changes from server
            await supabaseSyncService.sync()
            syncStatus = supabaseSyncService.getSyncStatus()
            lastSyncedAt = Date()
        } catch {
            syncStatus = .error
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}

// MARK: - Preview
#Preview {
    AccountProfileSheet(
        supabaseUrl: "https://your-project.supabase.co",
        supabaseKey: "your-anon-key",
        modelContainer: PreviewManager.shared.container
    )
}