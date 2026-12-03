// Phase 2: Authentication - Auth UI Views
// Sign in, OTP verification, and sync settings screens

import SwiftUI

// MARK: - Welcome / Backup Screen (Onboarding & Settings)

public struct BackupAndSyncScreen: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var authService: AuthService
    @ObservedObject var syncService: SyncService

    @State private var showSignIn = false
    @State private var showContinueWithoutAccount = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Hero illustration
                    Image(systemName: "icloud.and.arrow.up.fill")
                        .font(.system(size: 60, weight: .light))
                        .foregroundStyle(.blue.gradient)
                        .padding(.top, 20)

                    // Title & description
                    VStack(spacing: 12) {
                        Text("Back Up Your Progress")
                            .font(.title.bold())
                            .multilineTextAlignment(.center)

                        Text("""
                            Sign in to securely sync your workouts, nutrition, \
                            hydration, and Ember across devices. Your data stays \
                            private — only you can access it.

                            Works offline. Sync is optional.
                            """)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    // What gets synced
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Workouts & sets", systemImage: "dumbbell.fill")
                        Label("Hydration logs", systemImage: "drop.fill")
                        Label("Nutrition & macros", systemImage: "fork.knife")
                        Label("Pantry / Stash", systemImage: "takeoutbag.and.cup.and.straw.fill")
                        Label("Goals & settings", systemImage: "target")
                        Label("Ember companion state", systemImage: "flame.fill")
                    }
                    .font(.subheadline)
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

                    // What stays on device
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Stays on this device only:")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Label("HealthKit data (requires paid Apple account)", systemImage: "heart.fill")
                        Label("Voice recordings & transcripts", systemImage: "mic.fill")
                        Label("Ghost race replays (computed locally)", systemImage: "ghost.fill")
                    }
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding()
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))

                    // Action buttons
                    VStack(spacing: 12) {
                        Button {
                            showSignIn = true
                        } label: {
                            Label("Sign In with Email", systemImage: "envelope.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        Button {
                            showContinueWithoutAccount = true
                        } label: {
                            Label("Continue Without Account", systemImage: "xmark.circle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                    .padding(.horizontal)

                    // Privacy note
                    Text("No ads. No tracking. Your data, your rules.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.bottom, 20)
                }
                .padding()
            }
            .navigationTitle("Cloud Sync")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip") { dismiss() }
                }
            }
            .sheet(isPresented: $showSignIn) {
                SignInScreen(authService: authService, syncService: syncService)
            }
            .alert("Continue without an account?", isPresented: $showContinueWithoutAccount) {
                Button("Yes, skip sync", role: .cancel) { dismiss() }
                Button("No, sign in") { }
            } message: {
                Text("You can always enable sync later from Settings. All your data stays on this device.")
            }
        }
    }
}

// MARK: - Sign In Screen (Email OTP)

public struct SignInScreen: View {
    @ObservedObject var authService: AuthService
    @ObservedObject var syncService: SyncService

    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var code = ""
    @State private var isRequestingCode = false
    @State private var isVerifyingCode = false
    @State private var showError = false
    @State private var errorMessage = ""
    @FocusState private var focusedField: Field?

    enum Field { case email, code }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "envelope.badge.fill")
                        .font(.system(size: 50, weight: .light))
                        .foregroundStyle(.blue.gradient)

                    Text("Sign In with Email")
                        .font(.title2.bold())

                    Text("We'll send a 6-digit code to your email")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 20)

                // Email or Code field based on state
                if case .sendingCode(let sentEmail) = authService.state {
                    // Show code entry
                    VStack(spacing: 16) {
                        Text("Code sent to")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(sentEmail)
                            .font(.body.weight(.medium))

                        // 6-digit code input
                        HStack(spacing: 8) {
                            ForEach(0..<6, id: \.self) { index in
                                CodeDigitView(
                                    digit: index < code.count ? String(code[index]) : "",
                                    isFocused: focusedField == .code && index == code.count
                                )
                            }
                        }
                        .padding()
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

                        // Hidden text field for keyboard input
                        TextField("", text: $code)
                            .focused($focusedField, equals: .code)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .onChange(of: code) { _, newValue in
                                code = String(newValue.prefix(6).filter { $0.isNumber })
                                if code.count == 6 {
                                    verifyCode()
                                }
                            }
                            .frame(height: 0)
                            .opacity(0.01)

                        Button(isVerifyingCode ? "Verifying..." : "Verify & Sign In") {
                            verifyCode()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(isVerifyingCode || code.count != 6)

                        Button("Resend Code") {
                            resendCode(to: sentEmail)
                        }
                        .font(.subheadline)
                        .foregroundStyle(.blue)
                        .disabled(isRequestingCode)
                    }
                } else {
                    // Show email entry
                    VStack(spacing: 16) {
                        TextField("Email", text: $email)
                            .focused($focusedField, equals: .email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .padding()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                            .submitLabel(.continue)
                            .onSubmit {
                                requestCode()
                            }

                        Button(isRequestingCode ? "Sending..." : "Send Code") {
                            requestCode()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(isRequestingCode || !isValidEmail(email))
                    }
                }

                Spacer()

                // Error display
                if showError {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding()
                        .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // Cancel / Back
                Button("Back") {
                    if case .verifyingCode = authService.state {
                        // Go back to email entry - trigger state reset via sign out and re-request
                        Task { await authService.signOut() }
                    } else {
                        dismiss()
                    }
                }
                .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("Sign In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func requestCode() {
        guard isValidEmail(email) else { return }
        isRequestingCode = true
        showError = false

        Task {
            await authService.requestOTP(email: email)
            await MainActor.run {
                isRequestingCode = false
                focusedField = .code
            }
        }
    }

    private func verifyCode() {
        guard code.count == 6 else { return }
        isVerifyingCode = true

        Task {
            if case .sendingCode(let sentEmail) = authService.state {
                await authService.verifyOTP(email: sentEmail, code: code)
            }
            await MainActor.run {
                isVerifyingCode = false
                if authService.isAuthenticated {
                    dismiss()
                }
            }
        }
    }

    private func resendCode(to email: String) {
        isRequestingCode = true
        code = ""

        Task {
            await authService.requestOTP(email: email)
            await MainActor.run {
                isRequestingCode = false
            }
        }
    }

    private func isValidEmail(_ email: String) -> Bool {
        let regex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        return NSPredicate(format: "SELF MATCHES %@", regex).evaluate(with: email)
    }
}

// MARK: - Code Digit View

public struct CodeDigitView: View {
    let digit: String
    let isFocused: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .stroke(isFocused ? Color.blue : Color.secondary.opacity(0.3), lineWidth: isFocused ? 2 : 1)
                .frame(width: 44, height: 56)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))

            Text(digit)
                .font(.title.bold())
                .foregroundStyle(.primary)
        }
    }
}

// MARK: - Sync Settings Screen (Settings > Cloud)

public struct SyncSettingsScreen: View {
    @ObservedObject var authService: AuthService
    @ObservedObject var syncService: SyncService

    @State private var showSignOutAlert = false
    @State private var showDeleteCloudAlert = false
    @State private var showDeleteAccountAlert = false
    @State private var showMergeSummary = false
    @State private var mergeSummary = ""
    @State private var isSyncing = false

    var body: some View {
        List {
            // Account section
            Section {
                if authService.isAuthenticated, let user = authService.currentUser {
                    HStack {
                        Circle()
                            .fill(.blue.gradient)
                            .frame(width: 44, height: 44)
                            .overlay {
                                Text(user.initials)
                                    .font(.headline.bold())
                                    .foregroundStyle(.white)
                            }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Signed in")
                                .font(.headline)
                            Text(user.email)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    // Sync status
                    HStack {
                        Image(systemName: syncService.getSyncStatus().iconName)
                            .foregroundStyle(syncStatusColor)
                        Text(syncStatusText)
                            .font(.subheadline)
                        Spacer()
                        if let lastSync = syncService.getLastSyncedAt() as Date? {
                            if lastSync > Date.distantPast {
                                Text("Last synced \(lastSync, style: .relative) ago")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Button("Sync Now") {
                        Task { await performSync() }
                    }
                    .disabled(isSyncing || !syncService.canSync())
                } else {
                    Button {
                        // Show backup screen
                    } label: {
                        Label("Back Up & Sync", systemImage: "icloud.and.arrow.up")
                    }
                }
            } header: {
                Text("Account")
            }

            // Sync toggle
            if authService.isAuthenticated {
                Section {
                    Toggle("Enable Cloud Sync", isOn: syncBinding)
                        .onChange(of: syncBinding.wrappedValue) { _, newValue in
                            if newValue {
                                Task { await syncService.sync() }
                            }
                        }

                    if syncService.getSyncStatus() == .error {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text("Sync failed. Tap to retry.")
                                .foregroundStyle(.red)
                            Spacer()
                            Button("Retry") {
                                Task { await syncService.sync() }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }
                } header: {
                    Text("Sync")
                } footer: {
                    Text("When enabled, your data syncs automatically in the background.")
                }
            }

            // Danger zone
            if authService.isAuthenticated {
                Section {
                    Button(role: .destructive) {
                        showDeleteCloudAlert = true
                    } label: {
                        Label("Delete My Cloud Data", systemImage: "icloud.slash")
                    }

                    Button(role: .destructive) {
                        showSignOutAlert = true
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }

                    Button(role: .destructive) {
                        showDeleteAccountAlert = true
                    } label: {
                        Label("Delete Account", systemImage: "person.crop.circle.badge.xmark")
                    }
                } header: {
                    Text("Danger Zone")
                } footer: {
                    Text("Deleting cloud data removes it from the server but keeps local data. Deleting your account removes everything everywhere.")
                }
            }
        }
        .navigationTitle("Cloud Sync")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Sign out?", isPresented: $showSignOutAlert) {
            Button("Sign Out", role: .destructive) {
                Task { await authService.signOut() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You'll stay signed in on other devices. Local data stays on this device.")
        }
        .alert("Delete cloud data?", isPresented: $showDeleteCloudAlert) {
            Button("Delete", role: .destructive) {
                Task {
                    try? await syncService.deleteCloudData()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes all your data from the cloud. Local data on this device is NOT affected.")
        }
        .alert("Delete account?", isPresented: $showDeleteAccountAlert) {
            Button("Delete Forever", role: .destructive) {
                Task {
                    try? await authService.deleteAccount()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes your account and ALL data from all devices. This cannot be undone.")
        }
        .alert("Sync Complete", isPresented: $showMergeSummary) {
            Button("OK") {}
        } message: {
            Text(mergeSummary)
        }
    }

    private var syncBinding: Binding<Bool> {
        Binding(
            get: { syncService.getSyncStatus() != .offline },
            set: { _ in }
        )
    }

    private var syncStatusColor: Color {
        switch syncService.getSyncStatus() {
        case .complete: return .green
        case .syncing: return .blue
        case .error: return .red
        case .offline: return .secondary
        case .idle: return .secondary
        }
    }

    private var syncStatusText: String {
        switch syncService.getSyncStatus() {
        case .complete: return "Up to date"
        case .syncing: return "Syncing..."
        case .error: return "Sync error"
        case .offline: return "Offline"
        case .idle: return "Idle"
        }
    }

    private func performSync() async {
        isSyncing = true
        await syncService.sync()
        isSyncing = false
    }
}

// MARK: - What The App Stores Screen (Updated)

public struct WhatTheAppStoresScreen: View {
    var body: some View {
        List {
            Section("Stored Locally (Always)") {
                ForEach(localItems, id: \.0) { item in
                    Label(item.0, systemImage: item.1)
                }
            }

            Section("Synced to Cloud (When Enabled)") {
                ForEach(cloudItems, id: \.0) { item in
                    Label(item.0, systemImage: item.1)
                }
            }

            Section("Never Stored or Synced") {
                ForEach(neverItems, id: \.0) { item in
                    Label(item.0, systemImage: item.1)
                        .foregroundStyle(.tertiary)
                }
            }

            Section("Data Control") {
                NavigationLink("Export My Data") {
                    ExportDataScreen()
                }
                NavigationLink("Delete My Data") {
                    DeleteDataScreen()
                }
            }
        }
        .navigationTitle("What the App Stores")
        .navigationBarTitleDisplayMode(.inline)
    }

    private let localItems = [
        ("Workout sessions & sets", "dumbbell.fill"),
        ("Hydration logs", "drop.fill"),
        ("Nutrition & food logs", "fork.knife"),
        ("Pantry / Stash items", "takeoutbag.and.cup.and.straw.fill"),
        ("Goals & targets", "target"),
        ("Ember companion state", "flame.fill"),
        ("App settings & preferences", "gear"),
        ("Voice transcripts (local only)", "waveform"),
        ("Ghost race replays (computed locally)", "ghost.fill"),
    ]

    private let cloudItems = [
        ("Workout sessions & sets", "dumbbell.fill"),
        ("Hydration logs", "drop.fill"),
        ("Nutrition & food logs", "fork.knife"),
        ("Pantry / Stash items", "takeoutbag.and.cup.and.straw.fill"),
        ("Goals & targets", "target"),
        ("Ember companion state", "flame.fill"),
        ("App settings & preferences", "gear"),
    ]

    private let neverItems = [
        ("HealthKit data (requires paid Apple account)", "heart.fill"),
        ("Voice audio recordings", "mic.fill"),
        ("Biometric data", "figure.walk"),
        ("Advertising identifiers", "hand.raised.fill"),
    ]
}

// MARK: - Placeholder screens

public struct ExportDataScreen: View {
    var body: some View {
        Text("Export Data")
            .navigationTitle("Export Data")
    }
}

public struct DeleteDataScreen: View {
    var body: some View {
        Text("Delete Data")
            .navigationTitle("Delete Data")
    }
}