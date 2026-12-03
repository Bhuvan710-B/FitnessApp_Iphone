import SwiftUI
import SwiftData

public struct WhatTheAppStoresView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @Query private var workouts: [WorkoutSession]
    @Query private var foodLogs: [FoodLog]
    @Query private var waterLogs: [WaterLog]
    @Query private var supplies: [SupplyItem]
    @Query private var userProfiles: [UserProfile]
    
    @State private var showingDeleteConfirmation: Bool = false
    @State private var showingExportShareSheet: Bool = false
    @State private var exportJsonString: String = ""
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        privacyBanner
                        categoriesSection
                        actionsSection
                    }
                    .padding(16)
                }
            }
            .navigationTitle("What The App Stores")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.cyan)
                }
            }
            .confirmationDialog(
                "Delete All My Data?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Permanently Delete Everything", role: .destructive) {
                    performDataReset()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This action will erase all logged workouts, nutrition records, hydration entries, and pantry items from this device. Ember will reset to Spark. This cannot be undone.")
            }
            .sheet(isPresented: $showingExportShareSheet) {
                ShareSheet(activityItems: [exportJsonString])
            }
        }
    }
    
    private var privacyBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.green)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("100% On-Device & Private")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("No accounts, no external tracking, no cloud servers. All your health and fitness data lives solely on this iPhone.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.65))
                    .lineSpacing(2)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.green.opacity(0.3), lineWidth: 1))
    }
    
    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("STORED CATEGORIES")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(Color.white.opacity(0.5))
            
            VStack(spacing: 8) {
                storageCategoryRow(
                    icon: "figure.strengthtraining.traditional",
                    iconColor: .orange,
                    title: "Workouts & Exercises",
                    countString: "\(workouts.count) sessions",
                    detail: "Exercise logs, weights, reps, rest intervals, and Ghost snapshots"
                )
                
                storageCategoryRow(
                    icon: "fork.knife",
                    iconColor: Color(hex: "#73F233"),
                    title: "Nutrition & Meals",
                    countString: "\(foodLogs.count) meals",
                    detail: "Daily food entries, macronutrient totals, and cooking recipes"
                )
                
                storageCategoryRow(
                    icon: "drop.fill",
                    iconColor: .cyan,
                    title: "Hydration History",
                    countString: "\(waterLogs.count) logs",
                    detail: "Daily water consumption, learned habits, and volume targets"
                )
                
                storageCategoryRow(
                    icon: "cabinet.fill",
                    iconColor: .yellow,
                    title: "Home & Gym Pantry",
                    countString: "\(supplies.count) items",
                    detail: "Fridge, Freezer, Cupboard items, expiry dates, and shopping list"
                )
                
                storageCategoryRow(
                    icon: "flame.fill",
                    iconColor: .red,
                    title: "Ember Companion State",
                    countString: "Active",
                    detail: "Streak days, evolution stage, tone preference, and weekly feeling"
                )
            }
        }
    }
    
    private var actionsSection: some View {
        VStack(spacing: 12) {
            Button {
                prepareExport()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .bold))
                    Text("Export All My Data (JSON)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.cyan, in: RoundedRectangle(cornerRadius: 12))
            }
            
            Button(role: .destructive) {
                showingDeleteConfirmation = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text("Delete All My Data")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.red.opacity(0.3), lineWidth: 1))
            }
        }
        .padding(.top, 10)
    }
    
    private func storageCategoryRow(
        icon: String,
        iconColor: Color,
        title: String,
        countString: String,
        detail: String
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(iconColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(countString)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(iconColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(iconColor.opacity(0.15), in: Capsule())
                }
                
                Text(detail)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.55))
                    .lineLimit(2)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
    }
    
    private func prepareExport() {
        let exportDict: [String: Any] = [
            "exportDate": ISO8601DateFormatter().string(from: Date()),
            "privacy": "100% on-device private data",
            "workoutsCount": workouts.count,
            "workouts": workouts.map { [
                "name": $0.name,
                "date": ISO8601DateFormatter().string(from: $0.date),
                "durationSeconds": $0.durationSeconds,
                "exercisesCount": $0.exercises.count
            ] },
            "mealsCount": foodLogs.count,
            "meals": foodLogs.map { [
                "name": $0.name,
                "calories": $0.calories,
                "proteinGrams": $0.proteinGrams,
                "carbsGrams": $0.carbsGrams,
                "fatGrams": $0.fatGrams,
                "timestamp": ISO8601DateFormatter().string(from: $0.timestamp)
            ] },
            "waterLogsCount": waterLogs.count,
            "pantryCount": supplies.count,
            "pantry": supplies.map { [
                "name": $0.name,
                "category": $0.categoryRaw,
                "location": $0.storageLocationRaw,
                "currentQuantity": $0.currentQuantity,
                "unit": $0.unit
            ] }
        ]
        
        if let data = try? JSONSerialization.data(withJSONObject: exportDict, options: .prettyPrinted),
           let json = String(data: data, encoding: .utf8) {
            exportJsonString = json
            showingExportShareSheet = true
        }
    }
    
    private func performDataReset() {
        // Delete all data from SwiftData
        for w in workouts { modelContext.delete(w) }
        for f in foodLogs { modelContext.delete(f) }
        for w in waterLogs { modelContext.delete(w) }
        for s in supplies { modelContext.delete(s) }
        
        try? modelContext.save()
        
        // Reset defaults
        UserDefaults.standard.set(0, forKey: "todayWaterLoggedMl")
        UserDefaults.standard.set(0, forKey: "pendingWaterMl")
        UserDefaults.standard.set(0, forKey: "simulatedDayOffsetDays")
        UserDefaults.standard.removeObject(forKey: "lastWaterLogTimestamp")
        UserDefaults.standard.removeObject(forKey: "ghostRaceHistoryJSON")
        HydrationSyncService.shared.refreshFromContext(modelContext)
        
        // Cancel activities
        ActivityCoordinator.shared.cancelAllActivities()
        
        AppFeedbackService.shared.showSuccess("All data erased. Fresh start ready.")
        HapticFeedbackManager.shared.success()
        dismiss()
    }
}
