# BF-property Mobile v2

Modernized Flutter 3.50 / Dart 3 real estate application connected directly to the **BF-property v2 Rust + PostgreSQL API** — no Firebase, no Facebook Login.

- **คู่มือการใช้งานฉบับภาษาไทย (PDF)**: [docs/BF-property-Mobile-User-Manual-TH.pdf](docs/BF-property-Mobile-User-Manual-TH.pdf)
- **คู่มือการใช้งานฉบับภาษาไทย (Markdown + ภาพหน้าจอ)**: [docs/USER_MANUAL.md](docs/USER_MANUAL.md)
- **Assets**: All property-type images and API-seeded listing images are **100% copyright-free synthetic architectural vector illustrations** (zero real/copyrighted photos; legacy `screenshot/` folder removed).

<img src="docs/screenshots/mobile_home.png" alt="BF-property Mobile Preview" width="260" />

## Tech Stack

- **Flutter 3.50 / Dart 3.14** (Sound Null Safety, Material 3)
- **Riverpod 3** (`Notifier` / `AsyncNotifier` state management)
- **GoRouter 18** (declarative navigation with bottom-nav shell & auth guards)
- **Dio 5** (REST client with JWT auth interceptor & automatic 401 refresh retry)
- **flutter_map 8** (OpenStreetMap display & interactive pin picker)
- **flutter_secure_storage 11** & **shared_preferences**
- **image_picker** (multi-image listing uploads & avatar upload)
- **mocktail** & **flutter_test** (unit & widget tests)

## Features (Full Web Parity)

- Onboarding (3 slides persisted locally)
- Native Email/Password Sign In, Sign Up, Forgot & Reset Password (stored in PostgreSQL)
- Home with recommended listings, wired property type cards & popular province shortcuts
- Full Search & Advanced Filters (keyword, 77 Thai provinces, type, price range, size range, family size, bedrooms, bathrooms, parking, furnished toggle, sort, pagination)
- Property Detail (Exterior/Interior `PageView` gallery, specs, amenities, nearby places, OSM map, Google Maps launch, Share, Favorite toggle, **Contact Owner** sheet, **Interactive Mortgage Calculator** sheet)
- My Listings (search, status filter, quick status update, edit, **view inquiries**, delete confirmation)
- Multi-step Create / Edit Listing Wizard (type, specs, facilities, interactive OSM map picker, address, nearby places, multi-image upload)
- Favorites (pull-to-refresh, optimistic toggle with rollback on failure)
- Profile (view, edit, **avatar upload**, change password)
- Settings (Language `TH`/`EN`/`ZH`, Theme `System`/`Light`/`Dark`, **Real-time Currency `THB`/`USD`/`CNY`** from `open.er-api.com` / `frankfurter.dev` via Rust API with 1-tap refresh)
- Contact Us + Newsletter Subscribe & Terms & Conditions

## Git Branches & Tags

- `master` — **Current release**: BF-property Mobile v2 (Flutter 3.50 + Live FX + copyright-free illustrations + Thai PDF manual)
- `v1-legacy` (tag) — Original legacy Flutter codebase (backup snapshot)
- `feat/flutter-v2-full-features` — Feature branch merged into `master`

## Local Run Instructions

```bash
# Start BF-property v2 PostgreSQL + Rust API first, then:
flutter pub get

# Android Emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# iOS Simulator / Web / Desktop
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

## Testing

```bash
flutter analyze --no-fatal-infos
flutter test
```
