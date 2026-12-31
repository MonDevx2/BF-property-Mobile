# เอกสารทางเทคนิค BF-property Mobile v2 (Flutter 3.50)

เอกสารฉบับนี้จัดทำขึ้นสำหรับ **นักพัฒนา (Developers) และผู้ดูแลระบบ (Maintainers)** เพื่ออ้างอิงสถาปัตยกรรม โครงสร้างโค้ด การตั้งค่าเครือข่าย State Management Routing การทดสอบ และคำสั่ง Build ของแอป **BF-property Mobile v2**

- **ดาวน์โหลดเอกสารทางเทคนิคฉบับ PDF (ภาษาไทย)**: [BF-property-Mobile-Technical-Docs-TH.pdf](BF-property-Mobile-Technical-Docs-TH.pdf)
- **คู่มือการใช้งานสำหรับผู้ใช้ทั่วไป**: [USER_MANUAL.md](USER_MANUAL.md) · [BF-property-Mobile-User-Manual-TH.pdf](BF-property-Mobile-User-Manual-TH.pdf)

---

## 1. สถาปัตยกรรมและแพ็กเกจหลัก

- **Framework**: Flutter `3.50` / Dart `3.14` (`sdk: ^3.6.0`), Sound Null Safety, Material 3 (Warm Slate `#F5F7FA`, การ์ดขอบโค้ง `16px`, `tabularFigures`)
- **Backend Target**: เชื่อมต่อโดยตรงกับ **BF-property v2 Rust API** (`/api/v1`) — ไม่มี Firebase, Facebook Login หรือ Google Sign-In

| แพ็กเกจ (`pubspec.yaml`) | เวอร์ชัน | บทบาท |
| :--- | :--- | :--- |
| `flutter_riverpod` | `^3.0.0` | State management (`Notifier` / `AsyncNotifier`) |
| `go_router` | `^18.0.0` | Declarative routing, 5-tab `StatefulShellRoute.indexedStack`, deep links |
| `dio` | `^5.10.0` | HTTP client + JWT interceptor + automatic 401 refresh retry |
| `flutter_map` + `latlong2` | `^8.0.0` / `^0.9.1` | OpenStreetMap display และ interactive pin picker (`onTap`) |
| `flutter_secure_storage` | `^11.0.0` | จัดเก็บ `bf_access_token` / `bf_refresh_token` อย่างปลอดภัย |
| `shared_preferences` | `^2.5.0` | จัดเก็บค่า `locale`, `currency`, `themeMode`, `hasSeenOnboarding` |
| `image_picker` | `^1.2.0` | เลือกหลายรูป (`pickMultiImage(limit: 5)`) และรูปโปรไฟล์ |
| `intl`, `flutter_svg`, `url_launcher`, `share_plus` | ล่าสุด | ฟอร์แมตตัวเลข/เงิน, ไอคอน SVG, เปิด Google Maps, แชร์ลิงก์ |
| `mocktail`, `flutter_lints` | `^1.0.4` / `^6.0.0` | Unit/widget testing และ static analysis |

---

## 2. โครงสร้างโปรเจกต์

```text
BF-property-Mobile/
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── config/app_config.dart          # API_BASE_URL & resolveImageUrl()
│   │   ├── l10n/app_localizations.dart     # EN / TH / ZH dictionaries
│   │   ├── network/api_client.dart         # Dio + JWT + 401 token refresh
│   │   ├── theme/app_theme.dart            # Material 3 light/dark themes
│   │   └── utils/                          # currency_formatter, loan_calculator, thai_provinces, validators
│   ├── models/                             # auth_tokens, exchange_rates, inquiry, paginated_response, property, search_filter, user
│   ├── providers/                          # auth, core, exchange_rates, properties, settings
│   ├── repositories/                       # auth, favorite, inquiry, property, token_storage, user
│   ├── router/app_router.dart              # 16 GoRoutes + 5-tab shell
│   ├── screens/                            # auth, contact, favorites, home, listing_form, my_listings, onboarding, profile, property_detail, search, settings, terms
│   └── widgets/                            # property_card, loan_calculator_sheet, contact_owner_sheet
├── assets/
│   ├── fonts/                              # LINESeedSansTH-{Thin,Regular,Bold,ExtraBold,Black}.ttf + LICENSE.txt (SIL OFL 1.1)
│   ├── icons/                              # SVG icons
│   └── images/                             # ภาพประกอบเวกเตอร์ไร้ลิขสิทธิ์ (type-*.jpg, onboarding img1..3.png, avatar.png)
├── test/                                   # models_test, providers_test, utils_test, widgets_test (18 tests)
├── docs/                                   # USER_MANUAL.md, TECHNICAL_DOCS.md, PDFs, screenshots/
├── .env.example / analysis_options.yaml / pubspec.yaml / LICENSE
```

---

## 3. การตั้งค่า `API_BASE_URL` และคำสั่งรัน

`AppConfig.apiBaseUrl` (`lib/core/config/app_config.dart`) อ่านค่าจาก `--dart-define=API_BASE_URL=...`:
- หากไม่ระบุค่า: Android จะใช้ `http://10.0.2.2:8080` อัตโนมัติ, ส่วน iOS Simulator / Desktop / Web ใช้ `http://localhost:8080`
- `resolveImageUrl()` เติม `apiBaseUrl` ให้กับ path ที่ขึ้นต้นด้วย `/uploads/`

```bash
# ต้องเปิด PostgreSQL 17 + BF-property Rust API (พอร์ต 8080) ก่อน
flutter pub get

# Android Emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# iOS Simulator / Desktop / Web
flutter run --dart-define=API_BASE_URL=http://localhost:8080
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080

# Physical Device (แทนด้วย IP เครื่องโฮสต์ใน LAN)
flutter run --dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:8080
```

บัญชีทดลอง: `demo@bf-property.com` / `Password123!`

---

## 4. Network Layer, Auth & Exchange Rates

- **Authentication**: Native PostgreSQL JWT (`POST /api/v1/auth/login`, `/register`, `/refresh`, `/logout`, `/forgot-password`, `/reset-password`, `PUT /auth/change-password`). Token เก็บผ่าน `SecureTokenStorage` (`bf_access_token`, `bf_refresh_token`) และลบทั้งหมดเมื่อ logout
- **401 Refresh Flow (`lib/core/network/api_client.dart`)**: เมื่อเจอ HTTP 401 Dio interceptor จะเรียก `/auth/refresh` เพื่อขอคู่ token ใหม่และ retry request เดิมอัตโนมัติ
- **Real-time Exchange Rates (`lib/models/exchange_rates.dart`, `lib/providers/exchange_rates_provider.dart`)**:
  - ดึงข้อมูลจาก `GET /api/v1/reference/exchange-rates` (หรือ `?refresh=true` เมื่อผู้ใช้กด **ดึงค่าเงินล่าสุด**)
  - Fallback rates เมื่อออฟไลน์: `THB: 1.0`, `USD: 0.0294` (`34.0136`), `CNY: 0.206` (`4.8544`), `source: 'fallback'`, `isLive: false`
  - `CurrencyFormatter` รับ `customRates` เพื่อให้ทุกหน้าจอ (`home`, `search`, `detail`, `my_listings`, `loan_calculator_sheet`) แสดงราคาตามเรตสดตรงกัน

---

## 5. ตารางเส้นทาง (`lib/router/app_router.dart`)

| Route | Screen | หมายเหตุ |
| :--- | :--- | :--- |
| `/onboarding` | `OnboardingScreen` | `initialLocation` เมื่อ `hasSeenOnboarding == false` |
| `/home` | `HomeScreen` | Tab 1 ใน Bottom Navigation Shell |
| `/search` | `SearchScreen` | Tab 2 — ตัวกรองขั้นสูง 77 จังหวัด |
| `/favorites` | `FavoritesScreen` | Tab 3 — optimistic toggle + rollback |
| `/my-listings` | `MyListingsScreen` | Tab 4 — pull-to-refresh, status, edit, inquiries, delete |
| `/profile` | `ProfileScreen` | Tab 5 — สมัคร/ล็อกอิน หรือเมนูโปรไฟล์ |
| `/signin` / `/signup` / `/forgot-password` | Auth screens | Native email/password เท่านั้น |
| `/property/:slug` | `PropertyDetailScreen` | แกลเลอรี, OSM map, loan sheet, contact owner sheet |
| `/listing-form` | `ListingFormScreen` | Create/Edit Stepper 3 ขั้น (`state.extra as PropertyModel?`) |
| `/edit-profile` / `/change-password` | Profile screens | แก้ไขข้อมูล, อัปโหลด avatar, เปลี่ยนรหัสผ่าน |
| `/settings` / `/contact` / `/terms` | Utility screens | ภาษา/เรตสด/ธีม, ฟอร์มติดต่อ + newsletter, ข้อตกลง |

> **หมายเหตุ Data Mapping (`ListingFormScreen`)**: ฟอร์มบนมือถือส่ง `name`, `property_type`, `status`, `price`, `property_size`, `family_size`, `bedrooms`, `bathrooms`, `floors`, `parking_spaces`, `detail`, `latitude`, `longitude`, `address`, `landmark`, `sub_district`, `district`, `province`, `zip_code`, `furniture`, `central_services`, `outside_images`, `inside_images` (ช่อง `project_name`, `building`, `year_built`, `nearby_places` รองรับผ่าน Web wizard และ API โดยตรง)

---

## 6. การทดสอบ Static Analysis และ Production Builds

```bash
# Static analysis (ใช้ --no-fatal-infos สำหรับ Flutter 3.47+ material_ui info notices)
flutter analyze --no-fatal-infos

# Unit & Widget tests (models, providers, utils, widgets)
flutter test

# Production Builds
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com
flutter build web --release --dart-define=API_BASE_URL=https://api.example.com
```

ผลตรวจสอบล่าสุด:
- `flutter analyze --no-fatal-infos`: **0 errors / 0 warnings** (31 infos จาก `material_ui` ใน Flutter 3.47+)
- `flutter test`: **18/18 passed** (ครอบคลุม `ExchangeRates.fromJson`, `CurrencyFormatter`, `LoanCalculator`, providers และ widgets)
- `flutter build web`: **ผ่านสมบูรณ์**

---

## 7. Git Branching & นโยบาย Asset

- **`master`**: Release หลักของ BF-property Mobile v2 (Merge จาก `feat/flutter-v2-full-features`)
- **`v1-legacy` (tag)**: Snapshot สำรองโค้ด Flutter รุ่นเก่า
- **Asset Policy**: ลบโฟลเดอร์ `screenshot/` เก่า (2021) ออกหมดแล้ว และแทนที่ `assets/images/type-*.jpg` ทั้งหมดด้วยภาพประกอบเวกเตอร์ไร้ลิขสิทธิ์ 100%


---

## 8. รายละเอียดทางเทคนิคเพิ่มเติมในเวอร์ชัน v2.1

- **New Models**: `lib/models/engagement_models.dart` (`SavedSearchModel`, `AppNotificationModel`, `NotificationsPayload`, `OwnerAnalyticsModel`, `AdminOverviewModel`, `AdminPropertyModel`, `AdminReportModel`, `AdminUserModel`) + ขยาย `PropertyModel` (`listingIntent`, `rentDeposit`, `minLeaseMonths`, `isVerified`, `lastPrice`), `UserModel` (`emailVerifiedAt`, `isEmailVerified`, `isAdmin`), `InquiryModel` (`preferredDate`, `preferredTime`, `appointmentStatus`, `InquiryReplyModel`), และ `SearchFilter` (`listingIntent`, `verifiedOnly`, `minLat/maxLat/minLng/maxLng`).
- **New Repositories & Providers**: `alerts_repository.dart`, `admin_repository.dart`, `engagement_providers.dart` (`compareProvider`, `notificationsProvider`, `savedSearchesProvider`, `ownerAnalyticsProvider`).
- **New GoRouter Routes**: `/compare`, `/saved-searches`, `/notifications`, `/inquiries`, `/admin` (รวมเป็น 21 routes).
- **CI Workflow**: `.github/workflows/ci.yml` รัน `flutter pub get`, `flutter analyze --no-fatal-infos`, และ `flutter test`.
- **ผลทดสอบล่าสุด v2.1**: `flutter analyze --no-fatal-infos` **0 errors / 0 warnings**, `flutter test` **24/24 passed** (รวม `test/security_test.dart`), `flutter build web` **ผ่านสมบูรณ์ (Wasm dry run passed)**.

### 8.1 Security Hardening (OWASP MASVS)
- **Android Network & Backup**: เพิ่ม `android/app/src/main/res/xml/network_security_config.xml` (อนุญาต HTTP เฉพาะ `localhost`, `127.0.0.1`, `10.0.2.2`), ตั้ง `usesCleartextTraffic="false"` และ `allowBackup="false"` ใน `AndroidManifest.xml`
- **Secure Storage (`flutter_secure_storage` v11)**: เปิด `AndroidOptions(resetOnError: true, migrateWithBackup: false)` และ `IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device, synchronizable: false)`
- **API Client (`lib/core/network/api_client.dart`)**: เพิ่ม `isSameApiOrigin()` ป้องกัน Bearer token รั่วไปโดเมนอื่น และใช้ `Completer<String?>` deduplicate การ refresh token เมื่อเกิด 401 พร้อมกันหลาย request
- **URL & Route Guards**: `AppConfig.resolveImageUrl()` บล็อก `javascript:`, `data:`, `file:`, `vbscript:`, path traversal และ HTTP ภายนอก; GoRouter เพิ่ม `redirect` ป้องกันหน้า `/inquiries`, `/saved-searches`, `/notifications`, `/edit-profile`, `/change-password`, `/listing-form` (ต้องล็อกอิน) และ `/admin` (เฉพาะ `role == 'admin'`)
- **Change Password**: ออกจากระบบและพาไป `/signin` อัตโนมัติหลังเปลี่ยนรหัสผ่านสำเร็จ (สอดคล้องกับการ revoke session ฝั่ง Backend)

---

## 9. Real-Time Chat Architecture (v2.2)

- **Dependency**: เพิ่ม `web_socket_channel: ^3.0.0` (ทำงานได้ทั้ง Android, iOS, Desktop และ Flutter Web)
- **WS Endpoint Helper (`lib/core/config/app_config.dart`)**: `AppConfig.apiWsUrl` แปลง `http`/`https` ของ `apiBaseUrl` เป็น `ws`/`wss` ที่ path `/api/v1/chat/ws`
- **Data & Repository**: `lib/models/chat_models.dart` (`ChatRoomSummary`, `ChatMessageModel`, `ChatRoomsPayload`), `lib/repositories/chat_repository.dart` (`listRooms`, `openOrCreateRoom`, `listMessages`, `sendMessage`, `markRead`, `requestWsTicket`), และ `chatRepositoryProvider` ใน `core_providers.dart`
- **State & WS Lifecycle (`lib/providers/chat_provider.dart`)**: `ChatRoomsNotifier` จัดการขอ single-use ticket (`POST /chat/ws-ticket`), เชื่อมต่อ WebSocket, heartbeat ping ทุก `25s`, exponential backoff reconnect (`1s → 15s`), presence/unread tracking, broadcast `events` stream และตัดการเชื่อมต่อทันทีเมื่อ logout/dispose
- **Routes & Screens**: เพิ่ม `/chat` (`ChatRoomsScreen`) และ `/chat/:roomId` (`ChatConversationScreen`) ใน `app_router.dart` พร้อม auth redirect guard รวมเป็น **23 routes**
- **UI Entry Points**: ไอคอนแชท + badge บน `HomeScreen`, เมนูแชทสด + badge บน `ProfileScreen`, และปุ่ม **แชทกับผู้ขาย** บนแถบปุ่มล่างของ `PropertyDetailScreen`
- **Tests (`test/chat_test.dart`)**: ตรวจ `AppConfig.apiWsUrl`, JSON parsing, i18n parity ครบ 12 keys (`en`/`th`/`zh`), และ widget test ของ `ChatRoomsScreen`
- **ผลทดสอบล่าสุด v2.2**: `flutter analyze --no-fatal-infos` **0 errors, 0 warnings** · `flutter test` **28/28 passed** · `flutter build web` **ผ่านสมบูรณ์ (Wasm dry run passed)**

---

## 10. Rich Chat Upgrades, Agent Profile, Market Benchmark & 360° Tour (v2.3)

- **URL Safety (`lib/core/config/app_config.dart`)**: อนุญาตหมวด `chat` ใน `/uploads/` regex ของ `resolveImageUrl()` และเพิ่ม `isSafeExternalHttps(String? url)` (บังคับ `https://`, ไม่มี `userInfo`, ไม่มี control chars)
- **Models & Repositories**:
  - `lib/models/growth_models.dart` (`AgentSummary`, `AgentProfileStats`, `AgentProfileResponse`, `MarketStatsModel`, `PriceEstimateModel`, `PushSubscriptionModel`)
  - ขยาย `PropertyModel` (`isFeatured`, `featuredUntil`, `virtualTourUrl`, `videoTourUrl`), `UserModel` (`bio`, `agencyName`, `licenseNo`, `isVerifiedAgent`, `responseRate`), `ChatRoomSummary` (`isBlockedByMe`, `isBlockedByCounterpart`), `ChatMessageModel` (`messageType`, `metadata`)
  - เพิ่ม `lib/repositories/growth_repository.dart` (`growthRepositoryProvider`), ขยาย `ChatRepository` (`q`, `messageType`/`metadata`, `uploadChatImage`, `updateViewingCardStatus`, `blockUser`, `unblockUser`, `reportRoom`), ขยาย `AlertsRepository` (`listPushDevices`, `registerPushDevice`, `deletePushDevice`)
- **Providers, Routes & UI**:
  - `ChatRoomsNotifier`: รองรับ WS `message_updated` / `notification` และ `setCounterpartBlocked()`
  - เพิ่ม route **`/agent/:id`** (`AgentProfileScreen`) ใน `app_router.dart` (รวม **24 routes**)
  - อัปเกรด `ChatConversationScreen` (search bar, attachment bottom sheet, interactive viewing cards, fullscreen image `InteractiveViewer`, overflow block/report menu), `PropertyDetailScreen` (`_VirtualTourButton`, `_VirtualTourSheet`, `_MarketBenchmarkCard`, clickable Agent Card), `PropertyCard` (gold `★ Featured` pill), และ `SettingsScreen` (Push Alerts device toggle)
- **l10n & Tests (`test/v2_3_test.dart`)**: ขยาย key ครบ parity ทั้ง `en`, `th`, `zh` พร้อม tests ตรวจ `AppConfig.isSafeExternalHttps`, model deserialization และ widget badge `Featured`
- **ผลทดสอบล่าสุด v2.3**: `flutter analyze --no-fatal-infos` **0 errors, 0 warnings** · `flutter test` **32/32 passed** · `flutter build web --dart-define=API_BASE_URL=http://localhost:8090` **ผ่านสมบูรณ์ (Wasm dry run succeeded)**



---

## 11. Social Media Share & Configurable Bank Mortgage Rates (v2.4)

- **Config (`lib/core/config/app_config.dart`)**: เพิ่ม `webBaseUrl` (`--dart-define=WEB_BASE_URL`), `propertyShareUrl()`, `propertyOgImageUrl()`, `agentShareUrl()`, `agentOgImageUrl()`
- **Models & Repositories**:
  - เพิ่ม `BankInterestRate` ใน `lib/models/growth_models.dart` (`localizedName`, `localizedNote`, safe `brandColorValue`)
  - เพิ่ม `shareCount` ใน `PropertyModel` และ `totalShares` ใน `OwnerAnalyticsModel`
  - เพิ่ม `PropertyRepository.recordShare(propertyId, channel)`, `GrowthRepository.listBankRates()`, และ CRUD methods ใน `AdminRepository` (`listBankRates`, `createBankRate`, `updateBankRate`, `deleteBankRate`)
  - เพิ่ม `bankRatesProvider` ใน `lib/providers/core_providers.dart` (prefetch ใน `PropertyDetailScreen.build()` เพื่อให้แสดงทันทีเมื่อเปิดชีท)
- **Utilities & Widgets**:
  - `lib/core/utils/social_share.dart` (`SocialShareHelper`): สร้าง `Uri.https(...)` สำหรับ LINE, Facebook, X, WhatsApp, Telegram พร้อมตรวจ `isValidShareUrl()` และสร้างแคปชัน 3 ภาษา (`th`/`en`/`zh`)
  - `lib/widgets/social_share_sheet.dart`: Bottom sheet ใช้ซ้ำได้ใน `PropertyDetailScreen`, `MyListingsScreen`, และ `AgentProfileScreen`
  - `lib/widgets/loan_calculator_sheet.dart`: เพิ่ม optional `bankRates` parameter (คงเป็น `StatefulWidget` เพื่อเข้ากันกับ widget tests ที่ไม่ครอบ `ProviderScope`), ชิปเลือกธนาคาร, `SegmentedButton` สลับโปร 3 ปี / ระยะยาว และรายการเปรียบเทียบค่างวดทุกธนาคาร
  - `lib/screens/admin/admin_screen.dart`: ขยายเป็น 5 แท็บ เพิ่มแท็บ `Bank Rates` สำหรับ toggle `isActive` และ dialog แก้ไขอัตราดอกเบี้ย
- **l10n & Tests (`test/v2_4_test.dart`)**: เพิ่ม key parity ครบ `en`/`th`/`zh` และเพิ่ม 5 unit/widget tests ใหม่
- **ผลทดสอบล่าสุด v2.4**: `flutter analyze --no-fatal-infos` **0 errors, 0 warnings** · `flutter test` **37/37 passed** · `flutter build web --dart-define=API_BASE_URL=http://localhost:8090` **clean (Wasm dry run succeeded)**


---

## v2.5 Technical Architecture Additions

### 1. New Modules & Utilities
- `lib/core/utils/financial_tools.dart`: Pure-Dart calculators (`calculateMortgagePayment`, `calculateAffordability`, `calculateLandTransferFees`, `calculateRentalYield`) matching Web formulas.
- `lib/core/utils/qr_matrix.dart` & `lib/widgets/qr_code_view.dart`: Pure-Dart ISO/IEC 18004 QR encoder (ECC-L Versions 1–10 Mask 0, exact `0x77c4` format info LSB/MSB bit placement) + `CustomPainter` widget.
- `lib/screens/crm/crm_screen.dart`: Owner-scoped Lead Pipeline CRUD (6 stage chips, Add Lead dialog, stage dropdown, delete) + Unified Viewing Calendar tab + copyable RFC 5545 `.ics` export.
- `lib/models/growth_models.dart`: Added `avgRating`/`reviewCount` to `AgentSummary` plus `TransitStation`, `AgentReview`, `AgentReviewsResponse`, `PriceHistoryPoint`, `AgentLead`, and `CalendarEventItem`.
- `lib/models/search_filter.dart`: Added `transitStation`, `centerLat`, `centerLng`, `radiusKm` serialization.
- `lib/providers/core_providers.dart`: Added `transitStationsProvider` and `recentlyViewedProvider` (`SharedPreferences`, max 8 items).

### 2. Updated Screens & Routing (25 GoRoutes)
- Added auth-guarded route **`/crm`** (`lib/router/app_router.dart` → **25 total routes**).
- `loan_calculator_sheet.dart`: Full-width 4-mode `SegmentedButton` (`mortgage`, `dsr`, `transfer`, `yield`) with `showSelectedIcon: false` and compact padding so all 4 segments fit cleanly without horizontal clipping.
- `search_screen.dart`: 43-station BTS/MRT/ARL/SRT picker + radius chips, `CircleLayer` radius overlay, and zoom-aware grid clustering on `FlutterMap`.
- `property_detail_screen.dart`: `priceHistoryProvider` (`CustomPainter` line chart), `similarPropertiesProvider`, `recentlyViewedProvider.notifier.record`, and QR Brochure modal launching `/properties/{slug}/brochure`.
- `agent_profile_screen.dart`: Verified-interaction-only `AgentReviewsSection` with interactive 1–5★ review composer when `canReview` is true.

### 3. Verified Test & Build Totals (v2.5)
- **Navigation Shell Polish**: Replaced stock `NavigationBar` with custom floating pill [`BfBottomNavBar`](../lib/widgets/bf_bottom_nav_bar.dart) (animated teal top bar, dark-mode surface, `FittedBox(fit: BoxFit.scaleDown)` zero-truncation scaling for `TH/EN/ZH`) and redesigned `HomeScreen` AppBar with gradient logo badge, compact currency capsule, and rounded-square tinted action pills.
- `flutter analyze --no-fatal-infos`: **0 errors, 0 warnings**.
- `flutter test`: **44/44 passed** (including `test/v2_5_test.dart` covering financial formulas, QR format info bits, model JSON/filter serialization, 4-mode `LoanCalculatorSheet`, and `BfBottomNavBar` widget tests).
- `flutter build web --dart-define=API_BASE_URL=http://localhost:8090`: exit 0 (`✓ Built build/web`).

---

## จองโรงแรม BFhotel (ใช้กับ API v2.8 ขึ้นไป)

- แอปเรียก API ของ BF-property เท่านั้น แล้ว BF-property เรียก BFhotel ผ่าน API gateway คีย์ระหว่างระบบจึงไม่อยู่ในแอป
- `lib/repositories/hotel_repository.dart` เรียก `/hotels`, `/hotels/search` และ `/hotel-bookings/**` ส่วน `hotelsEnabledProvider` อ่าน `hotels_enabled` จาก `/system/status` เพื่อแสดงหรือซ่อนเมนู
- เส้นทางใหม่ 4 เส้น (รวม 29): `/hotels` เปิดดูได้ทุกคน ส่วน `/hotels/book`, `/hotel-bookings` และ `/hotel-bookings/:id` ต้องเข้าสู่ระบบ เมื่อเข้าสู่ระบบแล้วแอปจะพากลับมาที่เดิมด้วย `next` ซึ่งรับเฉพาะเส้นทางของโรงแรม
- ฟอร์มจองสร้าง UUID ครั้งเดียวต่อหนึ่งฟอร์ม การกดยืนยันซ้ำหลังเน็ตหลุดจึงไม่เกิดการจองซ้ำ
- หน้ารายละเอียดการจองโหลดใหม่ทุก 30 วินาทีเฉพาะตอนที่รอโรงแรม และโหลดใหม่เมื่อกลับมาจากแอปอื่น
- `ApiClient` ทำสำเนา `FormData` ก่อนส่งซ้ำหลังต่ออายุ token สลิปจึงส่งผ่านแม้ token หมดอายุระหว่างที่อยู่ในแอปธนาคาร
- ข้อความ 3 ภาษาอยู่ใน `lib/core/l10n/hotel_strings.dart` ใช้คำเดียวกับหน้าเว็บ ส่วนวันที่และเวลาใช้เวลาที่โรงแรม (UTC+7) เสมอ
- ชุดทดสอบอยู่ที่ `test/hotel_test.dart`

## แจ้งเตือน ลบบัญชี และประกาศเก่า (ใช้กับ API v2.9 ขึ้นไป)

- `lib/core/push/push_messaging.dart` ครอบ Firebase ไว้หลัง `PushMessaging` ถ้า build ไม่มีค่า `FIREBASE_*` ครบ 4 ค่า แอปใช้ `NoPushMessaging` และไม่เรียก Firebase เลย
- สวิตช์แจ้งเตือน (`pushProvider`) แสดงเมื่อแอปมีโปรเจกต์ Firebase และ `GET /notifications/push-config` ตอบ `mobile: true` แอปขอ token หลังผู้ใช้เปิดสวิตช์เท่านั้น และลบ token เมื่อออกจากระบบหรือลบบัญชี
- `lib/core/push/alert_link.dart` แปลงเส้นทางของเว็บในแจ้งเตือนเป็นหน้าของแอป ลิงก์ที่ไม่รู้จักหรือชี้ออกนอกแอปจะไม่ถูกเปิด
- `lib/widgets/app_events.dart` ปิด WebSocket ของแชทเมื่อแอปไปอยู่เบื้องหลัง (เซิร์ฟเวอร์จะส่งแจ้งเตือนแทน) เชื่อมต่อใหม่เมื่อกลับมา และส่งภาษาของแอปให้เซิร์ฟเวอร์ใช้กับอีเมลและแจ้งเตือน
- `/delete-account` เรียก `POST /auth/delete-account` พร้อมรหัสผ่าน และ `asked_at` ในประกาศทำให้การ์ดถามว่ายังว่างอยู่ไหม
- Android ใช้ช่องแจ้งเตือน `bf_alerts` ที่สร้างใน `MainActivity.kt`
- ชุดทดสอบอยู่ที่ `test/alerts_and_account_test.dart`
