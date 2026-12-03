# Fitness App Supabase Backend & iOS Sync Setup

## Overview
This project provides a production-ready Supabase backend and offline-first Swift sync layer for the FitnessApp iOS application.

## Prerequisites

1. **Supabase Project**: Create a new project at https://supabase.com
2. **Xcode 15+**: For iOS 17+ support
3. **Swift 5.9+**: For SwiftData and Supabase SDK compatibility

## Step 1: Supabase Project Setup

### 1.1 Run SQL Migrations

Execute the following migrations in your Supabase SQL editor (ordered by migration number):

1. `supabase/migrations/20240101000000_create_core_tables.sql`
2. `supabase/migrations/20240101000001_enable_rls.sql`
3. `supabase/migrations/20240101000002_create_user_profile_trigger.sql`

### 1.2 Configure Edge Functions

Deploy the following edge functions:

1. `supabase/functions/sync-delta/index.ts`
2. `supabase/functions/export-user-data/index.ts`
3. `supabase/functions/delete-account/index.ts`

To deploy:
```bash
supabase functions deploy sync-delta
supabase functions deploy export-user-data
supabase functions deploy delete-account
```

### 1.3 Set Environment Variables

Create a `.env` file:
```
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

Also set Apple Sign In configuration in Supabase Dashboard:
- App type: iOS
- Bundle ID: com.yourcompany.FitnessApp
- App Store ID: (optional)

### 1.4 Enable Apple Sign In

In Supabase Dashboard → Authentication → Providers:
- Enable "Sign in with Apple"
- Configure the Apple Developer settings:
  - Team ID
  - Key ID  
  - Private Key (from Apple Developer portal)

## Step 2: Xcode Project Setup

### 2.1 Add Swift Package Dependency

In Xcode:
1. File → Add Packages...
2. Add: `https://github.com/supabase/supabase-swift-sdk`
3. Also add: `https://github.com/apple/swift-openapi-runtime` (auto-resolved)

### 2.2 Configure Supabase Client

In your app initialization:

```swift
import Supabase

let supabase = SupabaseClient(
    supabaseUrl: Constants.supabaseUrl,
    anonKey: Constants.supabaseAnonKey
)
```

### 2.3 Add AccountProfileSheet

Use the provided `AccountProfileSheet` view:

```swift
let syncService = SupabaseSyncService(
    supabaseUrl: Constants.supabaseUrl,
    supabaseKey: Constants.supabaseAnonKey,
    modelContainer: ModelContainer(...)
)

AccountProfileSheet(
    supabaseUrl: Constants.supabaseUrl,
    supabaseKey: Constants.supabaseAnonKey,
    modelContainer: ModelContainer(...)
)
    .environmentObject(syncService)
```

### 2.4 Add Sign in with Apple

Ensure your `AppDelegate` or `SceneDelegate` handles Apple authentication:

```swift
func application(_ application: UIApplication,
                 didReceiveRemoteNotification userInfo: [String: NSObject],
                 fetchCompletionHandler completion: @escaping (UIBackgroundFetchResult) -> Void) -> Bool {
    // Handle Sign in with Apple continuation
    return true
}
```

## Step 3: Data Models Sync

### 3.1 SwiftData ↔ Supabase Mapping

| SwiftData Model | Supabase Table | Primary Key |
|----------------|----------------|-------------|
| UserProfile | profiles | id (uuid) |
| WorkoutSession | workouts | id (uuid) |
| ExerciseLog | workout_sets | id (uuid) |
| SetEntry | workout_sets | id (uuid) |
| WaterLog | water_logs | id (uuid) |
| FoodLog | food_logs | id (uuid) |
| DailyGoal | goals | id (uuid) |
| SupplyItem | pantry_items | id (uuid) |
| GhostSnapshot | ghost_snapshots | id (uuid) |

### 3.2 RLS Policies

All tables have Row-Level Security enabled with strict policies:
- Users can only SELECT/INSERT/UPDATE/DELETE rows where `auth.uid() = user_id`
- The `user_profiles` table has an auto-create trigger on `auth.users` insert

### 3.3 Offline Sync Flow

1. **App launches**: Check auth state, sign in if needed
2. **On Sign In**: `syncAfterSignIn()` fetches pending server changes
3. **After local saves**: `beginBackgroundSync(afterDelay:)` debounces and syncs
4. **Foreground phase**: Automatic sync begins after 3-second debounce
5. **Manual sync**: User can tap "Sync Now" in Account profile
6. **Full sync**: `fullSync()` uploads all local data and downloads all server data

## Step 4: Edge Functions Integration

### 4.1 sync-delta

Handles bidirectional delta sync:
- **Request**: `{ lastSyncedAt, deviceId, changes: { upserts: [...], tombstones: [...] } }`
- **Response**: Server changes since `lastSyncedAt`, with last-write-wins by `updated_at`

### 4.2 export-user-data

Returns complete JSON export for GDPR:
- **GET** `/functions/v1/export-user-data`
- **Response**: All user data grouped by table with export metadata

### 4.3 delete-account

Secure account deletion:
- **POST** `/functions/v1/delete-account`
- **Body**: `{ confirm: true }` (password optional, requires re-auth first)
- **Cascades**: Deletes all user data via `auth.users` → cascade → all tables

## Step 5: Testing

### 4.1 Unit Tests

Run the included test scripts:

```bash
# Test RLS policies
supabase psql -c "SELECT auth.uid();"

# Test sync delta
curl -X POST \
  -H "Authorization: Bearer <jwt>" \
  -H "Content-Type: application/json" \
  -d '{"lastSyncedAt":"2024-01-01T00:00:00Z"}' \
  https://your-project.supabase.co/functions/v1/sync-delta

# Test export
curl -H "Authorization: Bearer <jwt>" \
  https://your-project.supabase.co/functions/v1/export-user-data

# Test delete account
curl -X POST \
  -H "Authorization: Bearer <jwt>" \
  -H "Content-Type: application/json" \
  -d '{"confirm":true}' \
  https://your-project.supabase.co/functions/v1/delete-account
```

### 4.2 Integration Tests

1. **Sign in with Apple flow**: Test full authentication + sync
2. **Offline mode**: Work locally, then come online and verify sync
3. **Conflict resolution**: Modify same record locally and server, verify last-write-wins
4. **Soft delete**: Delete record locally, verify `deleted_at` tombstone, restore if needed

## Step 5: Deployment

### 5.1 Supabase

```bash
supabase db push        # Apply migrations
supabase functions deploy --all  # Deploy all edge functions
```

### 5.2 Xcode

1. Add Supabase Swift Package
2. Set `SUPABASE_URL` and `SUPABASE_ANON_KEY` in project Info.plist or Environment
3. Enable Associated Domains: `applinks:your-supabase-project.ref`
4. Configure Apple Sign In key in Xcode under Signing & Capabilities

## Step 6: Known Issues & Workarounds

### 6.1 Sign in with Apple Nonce

The Supabase Apple sign-in flow generates its own nonce. No manual nonce generation needed.

### 6.2 Soft Delete Restoration

To restore a soft-deleted record:
```sql
UPDATE table SET deleted_at = NULL WHERE id = '<uuid>' AND user_id = auth.uid();
```

### 6.3 Delta Sync Performance

For large datasets, consider:
- Chunking sync operations
- Using `sync_version` metadata for incremental upgrades
- Filtering by `updated_at` ranges

### 6.4 Network Dependency

All sync operations require network. Offline data remains in SwiftData but won't update until connectivity restores.

## Version History

| Version | Changes |
|---------|---------|
| 1.0.0 | Initial release with core tables, RLS, delta sync, export, delete-account |
| 1.1.0 | Add GhostSnapshot support, improved conflict resolution |
| 1.2.0 | Full bidirectional merge, enhanced error handling |