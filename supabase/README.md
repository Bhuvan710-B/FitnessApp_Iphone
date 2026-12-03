# Supabase Setup for Fitness App

## Quick Start

### 1. Create Supabase Project
1. Go to [supabase.com](https://supabase.com) and create a free project
2. Note your **Project URL** and **Anon Key** from Settings > API

### 2. Install Supabase CLI (optional but recommended)
```bash
# macOS
brew install supabase/tap/supabase

# Or via npm
npm install -g supabase
```

### 3. Link to your project
```bash
cd /Users/bhuvanbhandari/Downloads/fitness
supabase login
supabase link --project-ref YOUR_PROJECT_REF
```

### 4. Run Migrations
```bash
# Option A: Using Supabase CLI (recommended)
supabase db push

# Option B: Manual - Copy/paste each migration file into Supabase SQL Editor
# Run in order: 001, 002, 003, 004
```

### 5. Configure iOS App
1. Create `.xcconfig` files (see below)
2. Add Supabase Swift package to Xcode project
3. Configure `SupabaseSyncService` with your URL and key

---

## Environment Configuration

### Create `.xcconfig` files (git-ignored)

**Development (`Development.xcconfig`):**
```xcconfig
SUPABASE_URL = https://YOUR_PROJECT.supabase.co
SUPABASE_ANON_KEY = YOUR_ANON_KEY
```

**Release (`Release.xcconfig`):**
```xcconfig
SUPABASE_URL = https://YOUR_PROD_PROJECT.supabase.co
SUPABASE_ANON_KEY = YOUR_PROD_ANON_KEY
```

Add to `.gitignore`:
```
*.xcconfig
```

Reference in Xcode:
1. Project > Configurations > Set Debug to `Development` and Release to `Release`

---

## Database Schema Overview

### Tables (all with RLS)
| Table | Description | Rows/User |
|-------|-------------|-----------|
| `profiles` | User profile & preferences | 1 |
| `goals` | Daily fitness targets | 1 |
| `workouts` | Workout sessions | Many |
| `workout_sets` | Individual exercise sets | Many |
| `water_logs` | Hydration entries | Many (append-only) |
| `food_logs` | Nutrition entries | Many (append-only) |
| `pantry_items` | Pantry/Stash inventory | Many |
| `ember_state` | Gamification state | 1 |
| `user_settings` | App settings | 1 |
| `sync_metadata` | Per-device sync state tracking | 1/device |
| `ghost_snapshots` | Ghost race snapshots per exercise | Many |

### Security
- **Row Level Security enabled on ALL tables**
- Users can only access their own rows (`user_id = auth.uid()`)
- Triggers prevent `user_id` modification
- Constraints mirror app validation (reps 1-100, weight 0-500kg, etc.)

---

## Migration Files

Run in order:
1. `001_initial_schema.sql` - Tables, indexes, constraints
2. `002_rls_policies.sql` - Row Level Security policies
3. `003_triggers.sql` - Auto-updated_at and user_id protection
4. `004_test_rls.sql` - Test functions (run manually to verify)
5. `005_sync_metadata.sql` - Sync metadata table for delta sync tracking
6. `006_ghost_snapshots.sql` - Ghost race snapshots table

---

## Edge Functions

### `delete-account`
Deletes all user data and the auth user.
```bash
supabase functions deploy delete-account
```

---

## Seeding Demo Data

```bash
# Run seed script
supabase db seed

# Or manually run:
cat supabase/seeds/demo_user.sql | supabase db execute
```

---

## Free Tier Limits

| Resource | Limit |
|----------|-------|
| Database size | 500 MB |
| Auth users | 50,000 MAU |
| Bandwidth | 2 GB/month |
| Edge Functions | 500,000 invocations/month |
| Realtime | 200 concurrent connections |

**Note:** Free projects pause after 1 week of inactivity. Wake it up in the dashboard before demos.

---

## Testing RLS

Run `004_test_rls.sql` as two different users to verify isolation:

```sql
-- As user_a (with their JWT):
SELECT public.test_user_isolation();

-- As user_b (with their JWT):
SELECT public.test_user_isolation();

-- As service_role (to verify data exists for both):
SELECT public.test_cross_user_access(
    'USER_A_UUID'::UUID,
    'USER_B_UUID'::UUID
);
```

---

## Custom SMTP (for production email)

Supabase's built-in email is rate-limited. For production, configure custom SMTP:

**Option 1: SendGrid (100 emails/day free)**
1. Create SendGrid account
2. Create API Key with Mail Send permissions
3. In Supabase: Settings > Auth > SMTP Settings
   - Host: `smtp.sendgrid.net`
   - Port: `587`
   - Username: `apikey`
   - Password: `YOUR_SENDGRID_API_KEY`
   - From: `noreply@yourdomain.com`

**Option 2: Brevo / Sendinblue (300 emails/day free)**
1. Create Brevo account
2. Get SMTP credentials from Settings > SMTP & API
3. In Supabase: Settings > Auth > SMTP Settings
   - Host: `smtp-relay.brevo.com`
   - Port: `587`
   - Username: `YOUR_LOGIN`
   - Password: `YOUR_SMTP_KEY`
   - From: `noreply@yourdomain.com`

---

## When You Get Paid Apple Developer Account

Add to this project:
- [ ] Sign in with Apple provider (new `AuthProvider` implementation)
- [ ] Push Notifications / APNs setup
- [ ] CloudKit sync (optional alternative)
- [ ] Live Activity push-to-start via Edge Function + APNs
- [ ] TestFlight internal testing
- [ ] App Store Connect submission

---

## Useful Commands

```bash
# Check migration status
supabase migration list

# Reset local dev database
supabase db reset

# Generate types for Swift
supabase gen types typescript --project-id YOUR_REF > types.ts

# View logs
supabase logs

# Deploy all functions
supabase functions deploy

# Get project info
supabase status
```