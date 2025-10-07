# System3 - Time Budget Tracker

A cross-platform time tracking and budgeting application built with Flutter and Supabase.

## 🎯 Features

- **Time Tracking**: Start/stop timer sessions for projects
- **Budget Management**: Set time budgets (daily, weekly, monthly) for projects
- **Offline-First**: Local Isar database with sync capabilities
- **Multi-platform**: iOS, Android, Web support
- **Secure**: Row-level security with Supabase
- **Anonymous Auth**: Quick start without email/password

## 🏗️ Architecture

### Frontend (Flutter)
- **State Management**: Riverpod
- **Local Database**: Isar
- **HTTP Client**: Dio
- **Backend SDK**: Supabase Flutter

### Backend (Supabase)
- **Database**: PostgreSQL with RLS
- **Authentication**: Supabase Auth (Email, Anonymous)
- **Edge Functions**: TypeScript (Deno)
- **Real-time**: Supabase Realtime (future)

## 📁 Project Structure

```
system3/
├── app/                         # Flutter application
│   ├── lib/
│   │   ├── core/               # Core utilities
│   │   │   ├── supabase_client.dart
│   │   │   ├── local_db.dart
│   │   │   ├── models.dart
│   │   │   └── net.dart
│   │   ├── features/           # Feature modules
│   │   │   ├── auth/
│   │   │   ├── sessions/
│   │   │   └── budgets/
│   │   ├── state/              # Riverpod providers
│   │   ├── env/                # Environment config
│   │   └── main.dart
│   └── pubspec.yaml
│
└── backend/
    ├── supabase/
    │   ├── migrations/         # Database migrations
    │   │   └── 001_init.sql
    │   └── functions/          # SQL functions
    └── edge-functions/         # Edge Functions (TS)
        ├── sync/
        ├── budget-usage/
        └── notify/
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (>=3.4.0)
- Supabase account (https://supabase.com)
- Git

### 1. Clone the Repository

```bash
git clone <your-repo-url>
cd system3
```

### 2. Set Up Supabase

1. Create a new project at https://supabase.com
2. Go to SQL Editor and run the migration:
   ```bash
   backend/supabase/migrations/001_init.sql
   ```
3. Enable Anonymous authentication:
   - Go to Authentication > Providers
   - Enable "Anonymous Sign-Ins"

4. Deploy Edge Functions (optional):
   ```bash
   supabase functions deploy sync
   supabase functions deploy budget-usage
   ```

### 3. Configure the App

1. Copy the environment template:
   ```bash
   cd app/lib/env
   cp env.sample.dart env.dart
   ```

2. Edit `env.dart` with your Supabase credentials:
   ```dart
   class Env {
     static const supabaseUrl = 'https://YOUR-PROJECT.supabase.co';
     static const supabaseAnonKey = 'YOUR-ANON-KEY';
   }
   ```

   Find these values in your Supabase project settings:
   - Project Settings > API > Project URL
   - Project Settings > API > Project API keys > anon/public

### 4. Install Dependencies

```bash
cd app
flutter pub get
```

### 5. Generate Code

Generate Isar database schemas:

```bash
flutter pub run build_runner build
```

### 6. Run the App

```bash
flutter run
```

Or for a specific platform:
```bash
flutter run -d chrome      # Web
flutter run -d macos       # macOS
flutter run -d android     # Android
flutter run -d ios         # iOS
```

## 📊 Database Schema

### Tables

- **profiles**: User profile data
- **projects**: User projects
- **budgets**: Time budgets for projects
- **sessions**: Time tracking sessions
- **tags**: Session tags
- **session_tags**: Session-tag relationships
- **sync_log**: Sync operation log

### Key Features

- **RLS Policies**: All tables secured with user-level isolation
- **Triggers**: Auto-update timestamps and durations
- **Indexes**: Optimized for common queries
- **RPC Functions**: `compute_budget_usage` for efficient reporting

## 🔧 Development

### Code Generation

When you modify Isar collections in `core/local_db.dart`, regenerate:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Database Migrations

To add a new migration:

1. Create a new SQL file: `backend/supabase/migrations/00X_description.sql`
2. Run it in Supabase SQL Editor
3. Test thoroughly before deploying to production

### Testing

```bash
flutter test
```

## 🎨 App Features

### Sessions Page
- Start/stop timer for projects
- View session history
- Delete sessions
- Auto-calculate durations

### Budgets Page
- Create time budgets for projects
- Set daily/weekly/monthly goals
- View budget progress (future feature)

## 🔐 Security

- Row-level security (RLS) on all tables
- User isolation enforced at database level
- JWT-based authentication
- Anonymous sessions isolated per user

## 🚧 Roadmap

- [ ] Implement offline sync with outbox pattern
- [ ] Real-time updates via Supabase Realtime
- [ ] Budget usage visualization
- [ ] Export sessions to CSV
- [ ] Push notifications for budget alerts
- [ ] Project color customization
- [ ] Session notes and tags
- [ ] Multi-device sync

## 📝 License

See LICENSE file

## 🤝 Contributing

Contributions welcome! Please open an issue or PR.

---

## Python Environment Management (for future Python tools)

### Using pip-sys3 alias

In your `~/.zshrc`:

```bash
alias pip-sys3='pip install "$@" && /Users/maymaymei/coding/system3/.update_requirements.sh'
```

Then use `pip-sys3` instead of `pip install` to auto-update requirements.txt.

### Manual update

```bash
pip freeze > requirements.txt
```

### Restore environment

```bash
pip install -r requirements.txt
```
