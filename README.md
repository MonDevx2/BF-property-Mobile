<div align="center">

# BF-property Mobile

**Cross-platform Flutter 3.50 real estate application powered by the BF-property v2 Rust + PostgreSQL API**

[![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](pubspec.yaml)
[![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)](pubspec.yaml)
[![Riverpod](https://img.shields.io/badge/State-Riverpod%203-0f2d5c)](lib/providers)
[![GoRouter](https://img.shields.io/badge/Router-GoRouter%2018-0d9488)](lib/router/app_router.dart)
[![Tests](https://img.shields.io/badge/Tests-44%2F44%20Passing-16a34a)](#testing--builds)
[![Security](https://img.shields.io/badge/MASVS-Hardened-059669)](#whats-new-in-v21)
[![CI](https://img.shields.io/badge/CI-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)](.github/workflows/ci.yml)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Zero Firebase · Native email/password auth · Floating Pill Navbar · 4-Mode Financial Suite · Transit Radius & Map Clustering · QR Brochure · Price History & Verified Reviews · Agent CRM (.ics) · Rich Real-Time Chat · Real-time THB/USD/CNY FX · LINE Seed Sans TH

[Preview](#preview) · [Documentation](#documentation) · [Quick Start](#quick-start) · [Configuration](#configuration) · [Testing & Builds](#testing--builds)

</div>

---

## Preview

<p align="center">
  <img src="docs/screenshots/mobile_home.png" alt="BF-property Mobile Home" width="230" />
  <img src="docs/screenshots/mobile_search.png" alt="BF-property Mobile Search" width="230" />
  <img src="docs/screenshots/mobile_detail.png" alt="BF-property Mobile Property Detail" width="230" />
</p>

## Documentation

User guides and developer technical documentation are intentionally separated:

| Audience | Markdown | PDF (Thai) |
| :--- | :--- | :--- |
| **End Users** (Onboarding, Search, Financial Suite, Listing Stepper, QR Brochure, CRM, Rich Chat, Agents) | [docs/USER_MANUAL.md](docs/USER_MANUAL.md) | [docs/BF-property-Mobile-User-Manual-TH.pdf](docs/BF-property-Mobile-User-Manual-TH.pdf) |
| **Developers** (Architecture, Packages, Folder Structure, `API_BASE_URL`, Auth/401 Refresh, v2.5 Routes, Floating Pill Nav & WS) | [docs/TECHNICAL_DOCS.md](docs/TECHNICAL_DOCS.md) | [docs/BF-property-Mobile-Technical-Docs-TH.pdf](docs/BF-property-Mobile-Technical-Docs-TH.pdf) |

> Backend API & Web platform: [`MonDevx2/BF-property`](https://github.com/MonDevx2/BF-property) (Rust Axum 0.8 + PostgreSQL 17 + Next.js 16 SSR).

---

## Key Features

- **Onboarding & Navigation**: 3-slide persisted onboarding and a 5-tab Material 3 navigation shell (`Home`, `Search`, `Favorites`, `My Listings`, `Profile`).
- **Native Email/Password Auth**: Sign in, sign up, forgot/reset password, edit profile, upload avatar, and change password backed directly by PostgreSQL (zero Facebook / Google / Firebase SDKs).
- **Real-Time Currency Conversion (`THB` / `USD` / `CNY`)**: Live FX rates via Rust API (`open.er-api.com` / `frankfurter.dev`), AppBar 1-tap currency sheet, and live rate panel in Settings.
- **Multilingual & Themeable**: `TH` / `EN` / `ZH` localization, `System` / `Light` / `Dark` theme modes, and bundled **LINE Seed Sans TH** font (SIL OFL 1.1).
- **Search & Property Details**: 77 Thai provinces, advanced filters, price-per-unit display, exterior/interior gallery, OpenStreetMap view, Google Maps launch, Share, Favorite toggle (optimistic with rollback), **Contact Owner**, **Mortgage Calculator** bottom sheet (`15/20/25/30` year presets + principal/interest bar), **360° Virtual Tour**, **Market Price Benchmark**, and **Verified Agent Profile** (`/agent/:id`).
- **Listing Creation & Management**: 3-step create/edit Stepper (type & specs, interactive OpenStreetMap pin picker, amenities & multi-image upload up to 5 per category), pull-to-refresh, status updates, inquiry viewer, and delete confirmation.

## Tech Stack

| Component | Package / Version |
| :--- | :--- |
| **Framework** | Flutter `3.50` / Dart `3.14` (Material 3) |
| **State & Routing** | `flutter_riverpod ^3.0.0`, `go_router ^18.0.0` |
| **Networking & Storage** | `dio ^5.10.0` (JWT + 401 refresh), `flutter_secure_storage ^11.0.0`, `shared_preferences ^2.5.0` |
| **Maps, Chat & Media** | `flutter_map ^8.0.0`, `latlong2 ^0.9.1`, `web_socket_channel ^3.0.0`, `image_picker ^1.2.0`, `flutter_svg ^2.2.0` |
| **Utilities & Testing** | `intl`, `url_launcher`, `share_plus`, `mocktail`, `flutter_lints ^6.0.0` |
| **Typography** | Bundled **LINE Seed Sans TH** (`TTF`, 5 weights, SIL OFL 1.1) |

## Project Structure

```text
BF-property-Mobile/
├── lib/
│   ├── main.dart
│   ├── core/            # config (isSafeExternalHttps), l10n (th/en/zh), network (Dio), theme, utils
│   ├── models/          # auth, chat, engagement, exchange_rates, growth, inquiry, paginated, property, search_filter, user
│   ├── providers/       # auth, chat, core, exchange_rates, properties, settings
│   ├── repositories/    # admin, alerts (push devices), auth, chat (rich/block/report), favorite, growth, inquiry, property, token_storage, user
│   ├── router/          # app_router.dart (25 GoRoutes + 5-tab shell)
│   ├── screens/         # onboarding, auth, home, search, property_detail, agent, chat, crm, listing_form, my_listings, favorites, profile, settings, contact, terms
│   └── widgets/         # bf_bottom_nav_bar, property_card, loan_calculator_sheet (4-mode), qr_code_view, social_share_sheet, contact_owner_sheet
├── assets/
│   ├── fonts/           # LINESeedSansTH-{Thin,Regular,Bold,ExtraBold,Black}.ttf + LICENSE.txt
│   ├── icons/           # SVG icons
│   └── images/          # Copyright-free vector illustrations
├── test/                # models, providers, utils, widgets, security, chat, v2_3, v2_4, v2_5 tests (44 tests)
├── docs/                # Separated User Manual & Technical Docs (MD + TH PDFs + screenshots)
└── pubspec.yaml · analysis_options.yaml · .env.example · LICENSE
```

---

## Quick Start

### Prerequisites

- **Flutter 3.50+** / Dart 3.14+
- Running **BF-property v2.5 PostgreSQL + Rust API** on port `8080`

### Run Locally

```bash
flutter pub get

# Android Emulator (10.0.2.2 maps to host localhost)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# iOS Simulator / Desktop
flutter run --dart-define=API_BASE_URL=http://localhost:8080

# Flutter Web
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080

# Physical Device (replace with your machine's LAN IP)
flutter run --dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:8080
```

Demo accounts:
- Verified Agent / Seller: `demo@bf-property.com` / `Password123!` (`BF Premier Realty`)
- Admin / Buyer: `admin@bf-property.com` / `Admin123!`

## Configuration

| Flag (`--dart-define`) | Default | Notes |
| :--- | :--- | :--- |
| `API_BASE_URL` | `http://10.0.2.2:8080` (Android) / `http://localhost:8080` (other) | Base URL of the BF-property Rust API (no trailing slash) |

See `.env.example` and [docs/TECHNICAL_DOCS.md](docs/TECHNICAL_DOCS.md) for full details.

---

## Testing & Builds

```bash
# Static analysis (use --no-fatal-infos for Flutter 3.47+ material_ui info notices)
flutter analyze --no-fatal-infos

# Unit & Widget test suite
flutter test

# Release builds
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com
flutter build web --release --dart-define=API_BASE_URL=https://api.example.com
```

## What's New in v2.5 (Financial Suite, Transit Pro, QR/History & Agent CRM)

- **4-Mode Financial Suite**: Expanded `LoanCalculatorSheet` with `SegmentedButton` modes: **Mortgage + Bank Rates**, **DSR Affordability**, **Land Transfer Fees & Tax** (0.01% stimulus cap ≤ 7M THB, 50/50 split, SBT vs Stamp Duty), and **Rental Yield & ROI**.
- **Transit & Map Search Pro**: Curated Bangkok BTS/MRT/ARL/SRT station picker + radius chips, `CircleLayer` radius overlay, and zoom-aware grid marker clustering on `FlutterMap`.
- **QR Brochure, Price History & Verified Reviews**: Pure-Dart **ISO/IEC 18004 QR Code** modal linking to `/properties/{slug}/brochure`, automatic **Price History** line chart (`CustomPainter`), **Similar Properties** carousel, **Recently Viewed** strip (`SharedPreferences`), and verified-interaction-only **Agent Reviews** on `/agent/:id`.
- **Agent CRM (`/crm`, 25 total routes)**: Lead Pipeline CRUD with stage chips, Unified Viewing Calendar tab, and copyable RFC 5545 `.ics` export.

## What's New in v2.4 & v2.3 (Social Share, Bank Rates, Rich Chat & Growth Suite)

- **v2.4**: `SocialShareSheet` (5 platforms + share counter) and configurable **Thai Bank Mortgage Rates** (`BankInterestRate` chips + comparison table).
- **Rich Real-Time Chat**: Collapsible in-chat message search (`?q=`), attachment sheet for **Image / Floor Plan upload** (`?category=chat`), **Location Pin sharing**, interactive **Viewing Appointment Cards** (Confirm/Decline live via WS `message_updated`), fullscreen image preview, **Block / Unblock** user, **Report User**, and blocked composer banner.
- **Push Chat Alerts Toggle**: Settings switch registering/removing device endpoints via `GET/POST/DELETE /notifications/devices`.
- **Agent Profile (`/agent/:id`)**: Public verified agent badge, agency, license no., bio, response rate, KPI stats, and property list reachable from Property Detail's clickable Agent Card.
- **Featured Badge, Market Benchmark & 360° Tour**: Gold `★ Featured` badge on `PropertyCard` & Detail, live **Market Price Benchmark** progress bar (`below_market` / `fair_market` / `above_market`), and interactive drag-to-pan **360° Virtual Tour** bottom sheet with safe HTTPS external link guard (`AppConfig.isSafeExternalHttps`).

## What's New in v2.2 (Real-Time Buyer–Seller Chat)

- **Instant WebSocket Chat (`/chat` & `/chat/:roomId`)**: Added `web_socket_channel ^3.0.0`, `AppConfig.apiWsUrl`, `ChatRoomsNotifier` (single-use WS ticket auth, heartbeat ping, exponential backoff reconnect, unread badges, presence, typing, read receipts `✓`/`✓✓`), `ChatRoomsScreen` (All/Buying/Selling filters), `ChatConversationScreen`, and entry points on Home, Profile, and Property Detail.

## What's New in v2.1

- **Listing Form Full Parity**: Sale / Rent toggle, deposit & minimum lease months, condo project/building fields, floors, year built, family size selector, sub-district, landmark, dynamic nearby places rows, and uploaded thumbnail previews with `×` remove buttons.
- **Map Search, Compare & Alerts**: Toggle **List / Map View** in Search with `flutter_map` price pins & **"Search this area"**, compare up to **3 properties** (`/compare`), **Save Search** (`/saved-searches`), and **Notifications** (`/notifications`) with AppBar bell unread badges.
- **Appointments, Analytics, Trust & Admin**: Viewing date/time slots in Contact Owner, two-way **Inquiries & Appointments** (`/inquiries`), **Owner Analytics** KPI strip + search/status filter chips on My Listings, **Verified** & **Price Drop** badges, **Report Listing**, **Email Verification**, and **Admin Panel** (`/admin`).
- **OWASP MASVS Security Hardening**: Restricted Android cleartext traffic via `network_security_config.xml`, disabled `allowBackup`, hardened `flutter_secure_storage` v11 options, added `ApiClient` same-origin Bearer guard + `Completer` refresh lock, hardened `AppConfig.resolveImageUrl()`, and added GoRouter auth/admin route guards.
- **GitHub Actions CI**: Automated `flutter analyze --no-fatal-infos` and `flutter test` on every push/PR (`.github/workflows/ci.yml`).

Latest verified results (v2.5):
- `flutter analyze --no-fatal-infos`: **0 errors, 0 warnings**
- `flutter test`: **44/44 passed** (including `v2_5_test.dart` for financial tools, ISO/IEC 18004 QR format bits, transit/review/CRM models, 4-mode `LoanCalculatorSheet`, and `BfBottomNavBar`)
- `flutter build web`: **clean** (Wasm dry run succeeded)

---

## Branching & Releases

- `master` — Current BF-property Mobile v2.5 release
- `v1-legacy` (tag) — Backup snapshot of legacy Flutter codebase
- `feat/flutter-v2-full-features` — Merged feature branch

## Media & Font Licenses

- **Illustrations**: All property-type and seeded listing assets are **100% synthetic, copyright-free architectural vector illustrations** (legacy `screenshot/` folder removed).
- **Typography**: Bundled **LINE Seed Sans TH** font files are copyright LINE Corporation and distributed under the **SIL Open Font License 1.1** (`assets/fonts/LINESeedSansTH-LICENSE.txt`).

## Contributing

1. Create a feature branch from `master` (e.g., `git checkout -b feat/your-feature`).
2. Run `flutter analyze --no-fatal-infos` and `flutter test` before opening a Pull Request.

## License

Licensed under the [MIT License](LICENSE). Third-party font assets carry their own license (`SIL OFL 1.1`).
