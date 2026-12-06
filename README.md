# UZHAVAN360 (உழவன்360)

A native Flutter Android agricultural marketplace and rural employment mobile application connecting **Traders (வியாபாரி)**, **Land Owners (நில உரிமையாளர்)**, and **Workers (தொழிலாளி)** across Tamil Nadu, India.

---

## Core Architecture & Principles

- **Zero Inbuilt Business Data**: Zero sample crop names, prices, jobs, traders, owners, workers, or reviews. Every dashboard renders clean localized empty states until registered users submit live records.
- **Official LGD Location Master Only**: Administrative hierarchy (`Country -> State -> District -> Taluk -> Panchayat / Village`) is database-driven via verified Local Government Directory (LGD) records (`supabase/migrations/00003_lgd_location_master.sql` + `scripts/import_lgd_locations.py`), including **India → Tamil Nadu → Thoothukkudi → Kovilpatti → Idaiseval / Villiseri** and neighboring Taluks.
- **Clean Modular Architecture (`lib/`)**:
  - `lib/core/` — Theme (`AppColors`, `AppTheme` Material 3 with >=18sp text and >=56dp touch targets), 6-language localization (`ta` default, `en`, `te`, `kn`, `ml`, `hi`), Riverpod DI providers, validators, and typed errors.
  - `lib/domain/models/` — Normalized models matching the 13 PostgreSQL tables.
  - `lib/services/` — Abstract `BackendService` (`SupabaseBackendService` implementation allowing future backend migration), `LocalStorageService` (Hive + SharedPreferences), `VoiceService` (TTS + STT), `NotificationService` (FCM), and `ConnectivityService`.
  - `lib/data/repositories/` — Pure backend-driven repositories.
  - `lib/features/` — Modular feature packages (`auth`, `onboarding`, `location`, `trader`, `owner`, `worker`, `market`, `notifications`).

---

## Authentication & Multi-Role System

- **Single-Tap Google Sign-In**: Uses Supabase Google OAuth (`com.uzhavan360.uzhavan360://login-callback`) with no Phone OTP or email verification code friction.
- **Profile Setup**: Collects **Full Name**, **Age**, and **10-digit Phone Number** (saved without OTP verification), followed by searchable LGD **Location Selection** and **Multi-Role Selection**.
- **Seamless Role Switching**: Users with multiple enabled roles (`Trader`, `Owner`, `Worker`) can switch dashboards from the top switcher without logging in again.

---

## Key Feature Workflows

1. **Trader**: Add / Update 3-tier Crop Prices (`kg`, `quintal`, `ton`, `bag`) with Voice input and user-submitted crop suggestions, Preview & Confirm, My Prices (Edit / Delete / 24h stale indicator), 7-day & 30-day Price History, and Competitor Prices in the same Taluk.
2. **Owner**: Read-only Shared Trader Prices (`Taluk -> Optional Panchayat -> Trader -> Crops`), Create Job Post (Preview -> Publish with voice input), My Job Posts (`Open`, `Partially Filled`, `Full`, `Closed`), Group & Individual Applicants (Accept / Reject / consent-gated Call & WhatsApp), and Free Workers Board.
3. **Worker**: Read-only Shared Market Prices, Job Opportunities, Group (`groupSize <= remainingVacancies` validation) & Individual Applications, My Applications tracking, and I'm Free / Need Work availability posting.
4. **Voice Assistant & Notifications**: Floating mic/speaker button with Tamil/regional TTS and voice navigation commands (`விலை/price`, `வேலை/job`, `சுயவிவரம்/profile`, `முகப்பு/home`), plus PostgreSQL & FCM notification alerts.

---

## Database Setup (Supabase SQL Editor)

Execute in order in your Supabase **SQL Editor**:
1. `supabase/migrations/00001_initial_schema.sql` — 13 normalized tables & indexes (`users`, `user_roles`, `locations`, `trader_profiles`, `crop_prices`, `price_history`, `jobs`, `groups`, `job_applications`, `worker_availability`, `ratings`, `notifications`, `reports`).
2. `supabase/migrations/00002_rls_policies.sql` — Row Level Security enforcing role isolation and consent-gated phone privacy.
3. `supabase/migrations/00003_lgd_location_master.sql` — Official Indian LGD records (expandable via `scripts/import_lgd_locations.py`).

### Google Sign-In Setup in Supabase Dashboard
1. **Authentication → Providers → Google**: Enable and add your Google OAuth Client ID & Secret.
2. **Authentication → URL Configuration → Redirect URLs**: Add `com.uzhavan360.uzhavan360://login-callback`.

---

## Testing & APK Build Verification

Run static analysis and the full automated test suite:
```bash
flutter analyze
flutter test
```

Cloud Release APK builds automatically on every push to `main` via `.github/workflows/build_apk.yml`:
```bash
flutter build apk --release
```
