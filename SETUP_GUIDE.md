# Quick Setup Guide

This guide will help you set up the Time Budget app from scratch.

## Prerequisites

- [ ] Flutter SDK installed (version 3.4.0 or higher)
- [ ] Supabase account created at https://supabase.com
- [ ] Text editor or IDE (VS Code, Android Studio, etc.)

## Step-by-Step Setup

### 1. Setup Supabase Backend

#### Create Supabase Project
1. Go to https://supabase.com
2. Click "New Project"
3. Choose organization and enter project details:
   - Name: `time-budget` (or any name)
   - Database Password: (save this securely)
   - Region: Choose closest to you
4. Wait for project to be provisioned (~2 minutes)

#### Run Database Migration
1. In your Supabase dashboard, go to **SQL Editor**
2. Click **New Query**
3. Copy the entire contents of `backend/supabase/migrations/001_init.sql`
4. Paste into the query editor
5. Click **Run** (or press Cmd/Ctrl + Enter)
6. Verify success: You should see "Success. No rows returned"

#### Enable Anonymous Authentication
1. Go to **Authentication** > **Providers**
2. Scroll down to **Anonymous Sign-Ins**
3. Toggle **Enable anonymous sign-ins** to ON
4. Click **Save**

#### Get API Credentials
1. Go to **Settings** > **API**
2. Copy these values (you'll need them soon):
   - **Project URL**: `https://xxxxx.supabase.co`
   - **anon/public key**: `eyJhbGc...` (long token)

### 2. Configure Flutter App

#### Install Flutter Dependencies
```bash
cd app
flutter pub get
```

#### Configure Environment
1. Navigate to `app/lib/env/`
2. Open `env.dart` in your editor
3. Replace the placeholder values:
   ```dart
   class Env {
     static const supabaseUrl = 'https://xxxxx.supabase.co';  // Your Project URL
     static const supabaseAnonKey = 'eyJhbGc...';              // Your anon key
   }
   ```
4. Save the file

#### Generate Code
```bash
flutter pub run build_runner build
```

This generates the Isar database schemas. You might see warnings - that's OK!

### 3. Run the App

#### Option A: Run on Web (Easiest)
```bash
flutter run -d chrome
```

#### Option B: Run on macOS
```bash
flutter run -d macos
```

#### Option C: Run on iOS Simulator
```bash
open -a Simulator  # Open iOS Simulator first
flutter run
```

#### Option D: Run on Android
```bash
# Make sure Android emulator is running or device is connected
flutter run
```

### 4. Test the App

1. **Sign in**
   - Click "Continue as Guest" for anonymous login
   - Or use email/password to create an account

2. **Start a session**
   - Click the "Start Timer" button
   - The timer will begin tracking time
   - Click "Stop Timer" to end the session

3. **Create a budget**
   - Tap the "Budgets" tab at the bottom
   - Click the "+ New Budget" button
   - Select a project, period, and time goal
   - Click "Create"

## Troubleshooting

### Flutter pub get fails
```bash
flutter clean
flutter pub get
```

### Build runner fails
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### "No connected devices"
- For web: Make sure Chrome is installed
- For mobile: Make sure emulator is running or device is connected
- Check available devices: `flutter devices`

### Supabase connection errors
- Verify the URL and anon key in `env.dart` are correct
- Check that the migration was run successfully
- Ensure anonymous auth is enabled in Supabase dashboard

### App crashes on startup
- Check that you ran `flutter pub run build_runner build`
- Check that `env.dart` has valid credentials
- Look at the console output for specific error messages

## Next Steps

- Explore the app and test all features
- Check the main README.md for architecture details
- Review the database schema in `backend/supabase/migrations/001_init.sql`
- Customize the app for your needs!

## Optional: Deploy Edge Functions

If you want to use the sync and budget-usage edge functions:

1. Install Supabase CLI: https://supabase.com/docs/guides/cli
2. Login: `supabase login`
3. Link project: `supabase link --project-ref YOUR_PROJECT_ID`
4. Deploy functions:
   ```bash
   supabase functions deploy sync
   supabase functions deploy budget-usage
   ```

## Support

If you encounter issues:
1. Check the error message carefully
2. Review this guide step by step
3. Check the main README.md for more details
4. Open an issue on GitHub

Happy time tracking! ⏱️
