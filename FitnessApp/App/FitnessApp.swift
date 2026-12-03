import SwiftUI
import SwiftData

@main
struct FitnessApp: App {
    let container: ModelContainer
    @StateObject private var authService: AuthService
    @StateObject private var syncService: SyncService

    init() {
        // Eagerly register UNUserNotificationCenter delegate at app launch
        _ = NotificationManager.shared

        do {
            let schema = Schema([
                WorkoutSession.self,
                ExerciseLog.self,
                SetEntry.self,
                WaterLog.self,
                FoodLog.self,
                DailyGoal.self,
                UserProfile.self,
                SupplyItem.self,
                GhostSnapshot.self
            ])
            let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            self.container = try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error.localizedDescription)")
        }

        // Initialize services with Supabase credentials from Info.plist
        let supabaseUrl = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String ?? ""
        let supabaseAnonKey = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String ?? ""

        let modelContainer = ModelContainer.shared
        _authService = StateObject(wrappedValue: AuthService(provider: SupabaseAuthProvider(
            supabaseUrl: supabaseUrl,
            supabaseAnonKey: supabaseAnonKey
        )))
        _syncService = StateObject(wrappedValue: SyncService(
            supabaseUrl: supabaseUrl,
            supabaseAnonKey: supabaseAnonKey,
            modelContainer: modelContainer
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .environmentObject(authService)
                .environmentObject(syncService)
        }
        .modelContainer(container)
    }
}

// Extension to access shared model container
extension ModelContainer {
    static var shared: ModelContainer {
        let schema = Schema([
            WorkoutSession.self,
            ExerciseLog.self,
            SetEntry.self,
            WaterLog.self,
            FoodLog.self,
            DailyGoal.self,
            UserProfile.self,
            SupplyItem.self,
            GhostSnapshot.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try! ModelContainer(for: schema, configurations: [modelConfiguration])
    }
}

// Root view that handles auth state
struct RootView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var syncService: SyncService
    @AppStorage("hasOnboarded") private var hasOnboarded: Bool = false

    var body: some View {
        Group {
            if authService.isAuthenticated {
                if hasOnboarded {
                    MainTabView()
                } else {
                    OnboardingSheet()
                }
            } else {
                SignInScreen(authService: authService, syncService: syncService)
            }
        }
        .task {
            await syncService.sync()
        }
    }
}