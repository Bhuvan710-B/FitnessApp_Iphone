import SwiftUI
import SwiftData

public struct AccountProfileSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]
    
    @State private var userName: String = "Athlete"
    @State private var dailyCalories: Int = 2400
    @State private var dailyWaterMl: Int = 3000
    @State private var dailyProteinGrams: Double = 160
    @State private var showingSaveFeedback: Bool = false
    @State private var showingLocalSyncNotice: Bool = false
    
    private var profile: UserProfile {
        userProfiles.first ?? UserProfile()
    }
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Profile Header Card
                    VStack(spacing: Spacing.sm) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [SectionTheme.today.accentColor, SectionTheme.workouts.accentColor],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 80, height: 80)
                                .shadow(color: SectionTheme.today.accentColor.opacity(0.4), radius: 16, x: 0, y: 6)
                            
                            Text(userName.prefix(1).uppercased())
                                .font(.system(size: 32, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        
                        VStack(spacing: 2) {
                            Text(userName)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("PRO ATHLETE • LOCAL ACCOUNT")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(SectionTheme.today.accentColor)
                                .tracking(1.2)
                        }
                    }
                    .padding(.top, Spacing.md)
                    
                    // Authentication & Cloud Sync Card (Saved for later integration)
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        HStack {
                            Image(systemName: "applelogo")
                                .font(.system(size: 18))
                                .foregroundStyle(.white)
                            Text("APPLE ACCOUNT & CLOUD SYNC")
                                .font(FitnessTheme.Typography.caption)
                                .foregroundStyle(FitnessTheme.Colors.textSecondary)
                                .tracking(1.2)
                            Spacer()
                            Text("COMING SOON")
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.12), in: Capsule())
                                .foregroundStyle(Color.white.opacity(0.7))
                        }
                        
                        Button {
                            // Saved for Sign in with Apple integration
                            HapticFeedbackManager.shared.lightImpact()
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                showingLocalSyncNotice = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "applelogo")
                                Text("Sign In with Apple")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                        }
                        
                        if showingLocalSyncNotice {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.icloud.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(SectionTheme.today.accentColor)
                                Text("Cloud sync is coming soon — your data is safely stored locally on this device.")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(SectionTheme.today.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(SectionTheme.today.accentColor.opacity(0.35), lineWidth: 1))
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                        
                        HStack(spacing: 6) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(.green)
                            Text("Current State: 100% Private & Stored Locally via SwiftData")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.6))
                        }
                        .padding(.top, 4)
                    }
                    .padding(Spacing.md)
                    .layeredGlass(accent: SectionTheme.today.accentColor)
                    
                    // Daily Goals Customization
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        Text("TARGET GOALS")
                            .font(FitnessTheme.Typography.caption)
                            .foregroundStyle(SectionTheme.today.accentColor)
                            .tracking(1.2)
                        
                        VStack(spacing: Spacing.sm) {
                            goalRow(
                                title: "Daily Calories",
                                val: "\(dailyCalories) kcal",
                                icon: "flame.fill",
                                color: SectionTheme.workouts.accentColor,
                                onIncrement: { dailyCalories += 100 },
                                onDecrement: { dailyCalories = max(1200, dailyCalories - 100) }
                            )
                            
                            goalRow(
                                title: "Daily Water Goal",
                                val: "\(dailyWaterMl) ml",
                                icon: "drop.fill",
                                color: SectionTheme.hydration.accentColor,
                                onIncrement: { dailyWaterMl += 250 },
                                onDecrement: { dailyWaterMl = max(1000, dailyWaterMl - 250) }
                            )
                            
                            goalRow(
                                title: "Daily Protein",
                                val: "\(Int(dailyProteinGrams)) g",
                                icon: "leaf.fill",
                                color: SectionTheme.nutrition.accentColor,
                                onIncrement: { dailyProteinGrams += 10 },
                                onDecrement: { dailyProteinGrams = max(50, dailyProteinGrams - 10) }
                            )
                        }
                    }
                    .padding(Spacing.md)
                    .layeredGlass(accent: SectionTheme.today.accentColor)
                    
                    // Save Button
                    Button {
                        saveProfile()
                    } label: {
                        HStack {
                            Image(systemName: "checkmark")
                            Text("Save Profile Settings")
                        }
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(SectionTheme.today.accentColor, in: RoundedRectangle(cornerRadius: 14))
                        .shadow(color: SectionTheme.today.accentColor.opacity(0.4), radius: 10, y: 4)
                    }
                    .sensoryFeedback(.success, trigger: showingSaveFeedback)
                }
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .navigationTitle("Account & Goals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(SectionTheme.today.accentColor)
                }
            }
            .onAppear {
                userName = profile.name
                dailyCalories = profile.dailyCalorieTarget
                dailyWaterMl = profile.dailyWaterTargetMl
                dailyProteinGrams = profile.dailyProteinTargetGrams
            }
        }
    }
    
    private func goalRow(title: String, val: String, icon: String, color: Color, onIncrement: @escaping () -> Void, onDecrement: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)
                .frame(width: 28)
            
            Text(title)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(.white)
            
            Spacer()
            
            Text(val)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .padding(.trailing, 6)
            
            HStack(spacing: 4) {
                Button(action: onDecrement) {
                    Image(systemName: "minus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                Button(action: onIncrement) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private func saveProfile() {
        let target: UserProfile
        if let existing = userProfiles.first {
            target = existing
        } else {
            let newProfile = UserProfile()
            modelContext.insert(newProfile)
            target = newProfile
        }
        target.name = userName
        target.dailyCalorieTarget = dailyCalories
        target.dailyWaterTargetMl = dailyWaterMl
        target.dailyProteinTargetGrams = dailyProteinGrams
        _ = modelContext.safeSave(actionDescription: "saving profile settings")
        HydrationSyncService.shared.refreshFromContext(modelContext)
        showingSaveFeedback.toggle()
        dismiss()
    }
}
