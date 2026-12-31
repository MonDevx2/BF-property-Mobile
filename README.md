# BF-property Mobile

แอปอสังหาริมทรัพย์บนมือถือ เขียนด้วย Flutter ใช้งานร่วมกับ REST API ของ BF-property (Rust + PostgreSQL)

[![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](pubspec.yaml)
[![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)](pubspec.yaml)
[![Riverpod](https://img.shields.io/badge/State-Riverpod%203-0f2d5c)](lib/providers)
[![GoRouter](https://img.shields.io/badge/Router-GoRouter%2018-0d9488)](lib/router/app_router.dart)
[![CI](https://img.shields.io/badge/CI-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)](.github/workflows/ci.yml)
[![License](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

[ภาพรวม](#ภาพรวม) · [ฟีเจอร์](#ฟีเจอร์หลัก) · [เริ่มต้นใช้งาน](#เริ่มต้นใช้งาน) · [การตั้งค่า](#การตั้งค่า) · [ทดสอบ](#การทดสอบและ-build) · [เอกสาร](#เอกสารประกอบ)

---

## ภาพรวม

BF-property Mobile คือแอปฝั่งผู้ใช้ของแพลตฟอร์ม BF-property ทำงานได้บน Android, iOS และเว็บ ผู้ใช้ค้นหาประกาศ คำนวณสินเชื่อ คุยกับผู้ขาย และลงประกาศของตัวเองได้จากมือถือ ข้อมูลทั้งหมดมาจาก API ของ [BF-property](https://github.com/MonDevx2/BF-property) จึงต้องเปิด API นั้นก่อนใช้งาน

เข้าสู่ระบบด้วยอีเมลและรหัสผ่านที่เก็บใน PostgreSQL ของฝั่ง API ไม่มีการล็อกอินผ่าน Facebook/Google ส่วน Firebase ใช้เฉพาะส่งแจ้งเตือนถึงเครื่อง และปิดอยู่จนกว่าจะ[ตั้งค่า](#แจ้งเตือนถึงเครื่อง)

## ภาพตัวอย่าง

| หน้าแรก | ค้นหา | รายละเอียดประกาศ | Financial Suite |
| :---: | :---: | :---: | :---: |
| ![Home](docs/screenshots/mobile_home.png) | ![Search](docs/screenshots/mobile_search.png) | ![Detail](docs/screenshots/mobile_detail.png) | ![Financial](docs/screenshots/mobile_financial_suite.png) |

## ฟีเจอร์หลัก

**การใช้งานทั่วไป**
- Onboarding 3 หน้า และแถบนำทางแบบ Floating Pill 5 แท็บ: หน้าแรก, ค้นหา, รายการโปรด, ประกาศของฉัน, โปรไฟล์
- สมัครสมาชิก เข้าสู่ระบบ ลืมรหัสผ่าน แก้โปรไฟล์ เปลี่ยนรูปและรหัสผ่าน และลบบัญชีได้จากหน้าตั้งค่า
- แจ้งเตือนถึงเครื่องแม้ปิดแอปอยู่ แตะแล้วเปิดแชท ประกาศ หรือการจองนั้นทันที (ต้องตั้งค่า Firebase)
- เมนูห้องเช่าของฉันในหน้าบัญชี และแจ้งเตือนเรื่องค่าเช่ากับแจ้งซ่อม จะเปิดหน้าเว็บของ BF-property
- ภาษาไทย อังกฤษ จีน, ธีมสว่าง มืด หรือตามระบบ และแสดงราคาเป็น THB, USD หรือ CNY

**ค้นหาและดูประกาศ**
- ค้นหา 77 จังหวัดพร้อมตัวกรองละเอียด สลับมุมมองรายการกับแผนที่ และค้นหาในพื้นที่ที่เลื่อนดูอยู่
- เลือกสถานีรถไฟฟ้า BTS/MRT/ARL/SRT แล้วค้นตามรัศมี พร้อมจัดกลุ่มหมุดบนแผนที่
- หน้ารายละเอียดมีแกลเลอรีรูป แผนที่ ทัวร์ 360° เทียบราคากับตลาด ประวัติราคา ประกาศใกล้เคียง และ QR Code โบรชัวร์
- เปรียบเทียบได้สูงสุด 3 ประกาศ, บันทึกการค้นหา และรับแจ้งเตือนราคาลด
- เครื่องคิดเงิน 4 โหมด: ผ่อนบ้านเทียบธนาคาร, DSR, ค่าโอนและภาษี, ผลตอบแทนการปล่อยเช่า

**ลงประกาศและติดตามลูกค้า**
- ฟอร์มลงประกาศ 3 ขั้นตอน: ข้อมูลทรัพย์, ปักหมุดบนแผนที่, สิ่งอำนวยความสะดวกและรูป (หมวดละไม่เกิน 5 รูป)
- จัดการประกาศของฉัน ดูสถิติ เปลี่ยนสถานะ และอ่านข้อความสอบถาม
- ตอบว่าประกาศเก่ายังว่างอยู่ไหมได้จากหน้าประกาศของฉัน
- เห็นว่าประกาศไหนรอตรวจ และประกาศไหนต้องแก้ พร้อมเหตุผลจากทีมงาน
- Agent CRM: pipeline ลูกค้า ปฏิทินนัดดูทรัพย์ และคัดลอกไฟล์ `.ics`

**จองโรงแรม BFhotel**
- ค้นหาห้องว่างตามวันและจำนวนผู้เข้าพัก ดูราคารวมภาษีและเงื่อนไขก่อนจอง (ต้องเข้าสู่ระบบก่อนยืนยันการจอง)
- โอนมัดจำด้วย QR พร้อมเพย์ของโรงแรม ส่งสลิปจากคลังรูป และดูสถานะที่อัปเดตเอง
- ยกเลิกการจองโดยเห็นค่าธรรมเนียมและยอดเงินคืนก่อนยืนยัน และรับแจ้งเตือนเมื่อโรงแรมตอบกลับ
- เมนูโรงแรมจะแสดงเมื่อ API ของ BF-property เชื่อมกับ BFhotel แล้วเท่านั้น (ค่า `hotels_enabled` จาก `/api/v1/system/status`)

**แชทเรียลไทม์**
- แชทผ่าน WebSocket แสดงสถานะออนไลน์ กำลังพิมพ์ และอ่านแล้ว พร้อมเชื่อมต่อใหม่อัตโนมัติ
- ส่งรูปหรือแปลน แชร์ตำแหน่ง ส่งการ์ดนัดดูทรัพย์ ค้นหาข้อความ บล็อกและรายงานผู้ใช้

**ความปลอดภัย (ตามแนวทาง OWASP MASVS)**
- เก็บ token ใน `flutter_secure_storage`, ต่ออายุ token อัตโนมัติเมื่อได้ 401 โดยกันการ refresh ซ้อน
- ปิด cleartext traffic บน Android และปิด `allowBackup`, ตรวจลิงก์ภายนอกว่าเป็น HTTPS ที่อนุญาตก่อนเปิด

## เทคโนโลยีที่ใช้

| ส่วน | เทคโนโลยี |
| :--- | :--- |
| Framework | Flutter 3.50, Dart 3.14, Material 3 |
| State และ Routing | `flutter_riverpod ^3.0.0`, `go_router ^18.0.0` (30 routes) |
| Network และ Storage | `dio ^5.10.0`, `flutter_secure_storage ^11.0.0`, `shared_preferences ^2.5.0` |
| แผนที่ แชท และสื่อ | `flutter_map ^8.0.0`, `latlong2`, `web_socket_channel ^3.0.0`, `image_picker`, `flutter_svg` |
| แจ้งเตือน | `firebase_core`, `firebase_messaging` (ไม่บังคับ) |
| อื่น ๆ | `intl`, `url_launcher`, `share_plus`, `mocktail`, `flutter_lints ^6.0.0` |
| ฟอนต์ | LINE Seed Sans TH (5 น้ำหนัก, SIL OFL 1.1) |

## โครงสร้างโปรเจค

```text
BF-property-Mobile/
├── lib/
│   ├── main.dart
│   ├── core/           # config, l10n (th/en/zh), network (Dio), push, theme, utils
│   ├── models/         # auth, chat, engagement, exchange_rates, growth, hotel, inquiry, property, user ฯลฯ
│   ├── providers/      # auth, chat, core, exchange_rates, hotel, properties, push, settings
│   ├── repositories/   # admin, alerts, auth, chat, favorite, growth, hotel, inquiry, property, token_storage, user
│   ├── router/         # app_router.dart
│   ├── screens/        # onboarding, auth, home, search, property_detail, hotels, agent, chat, crm, listing_form ฯลฯ
│   └── widgets/        # bf_bottom_nav_bar, property_card, loan_calculator_sheet, qr_code_view ฯลฯ
├── assets/             # fonts, icons, images
├── test/               # unit และ widget tests (74 รายการ)
├── docs/               # คู่มือผู้ใช้, เอกสารเทคนิค, PDF และ screenshots
├── android/ · ios/ · web/
└── pubspec.yaml
```

## เริ่มต้นใช้งาน

### สิ่งที่ต้องมี
- Flutter 3.50 ขึ้นไป (Dart 3.14)
- API ของ [BF-property](https://github.com/MonDevx2/BF-property) v2.5 ขึ้นไป (การตรวจประกาศและบทบาทใหม่ต้องใช้ v2.7 ส่วนแจ้งเตือน ลบบัญชี และยืนยันประกาศต้องใช้ v2.9) ที่รันอยู่บนพอร์ต `8080`

### ติดตั้งและรัน

```bash
flutter pub get

# Android Emulator (10.0.2.2 คือ localhost ของเครื่องหลัก)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# iOS Simulator หรือ Desktop
flutter run --dart-define=API_BASE_URL=http://localhost:8080

# เว็บ
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080

# มือถือจริง (ใส่ IP ของเครื่องที่รัน API ในวง LAN)
flutter run --dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:8080
```

### บัญชีทดสอบ

| อีเมล | รหัสผ่าน | บทบาท |
| :--- | :--- | :--- |
| `demo@bf-property.com` | `Password123!` | นายหน้าที่ยืนยันแล้ว / ผู้ขาย |
| `admin@bf-property.com` | `Admin123!` | ผู้ดูแลระบบ / ผู้ซื้อ |

> บัญชีเหล่านี้มาจากข้อมูลตัวอย่างของฝั่ง API ใช้สำหรับทดสอบเท่านั้น

## การตั้งค่า

ส่งค่าผ่าน `--dart-define` ตอนรันหรือ build

| ตัวแปร | ค่าเริ่มต้น | คำอธิบาย |
| :--- | :--- | :--- |
| `API_BASE_URL` | `http://10.0.2.2:8080` (Android), `http://localhost:8080` (อื่น ๆ) | ที่อยู่ API ของ BF-property ไม่ต้องมี `/` ปิดท้าย |
| `WEB_BASE_URL` | พอร์ต `3000` ของเครื่องเดียวกับ API | ที่อยู่เว็บ ใช้กับลิงก์แชร์และนโยบายความเป็นส่วนตัว |
| `SUPPORT_EMAIL` | ว่าง | อีเมลติดต่อทีมงานในหน้าติดต่อเรา ถ้าว่างจะไม่แสดง |
| `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_PROJECT_ID` | ว่าง | ใช้กับแจ้งเตือนถึงเครื่อง ต้องใส่ครบทั้ง 4 ค่า |

ดูตัวอย่างใน `.env.example` และรายละเอียดใน [docs/TECHNICAL_DOCS.md](docs/TECHNICAL_DOCS.md)

## การทดสอบและ Build

```bash
# ตรวจโค้ด
flutter analyze --no-fatal-infos

# รันเทสต์
flutter test

# Build สำหรับใช้งานจริง
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com
flutter build web --release --dart-define=API_BASE_URL=https://api.example.com
```

ผลล่าสุด: `flutter analyze` ไม่มี error หรือ warning, `flutter test` ผ่าน 74/74 และ `flutter build web` สำเร็จ CI บน GitHub Actions รันทั้ง analyze และ test ทุกครั้งที่ push หรือเปิด PR

## Release อัตโนมัติ

ทุกครั้งที่ merge เข้า `master` GitHub Actions จะรันเทสต์ build แล้วออก Release ใหม่ให้เอง โดยเริ่มที่ v2.5.0 ถ้ามีขั้นตอนไหนไม่ผ่านจะไม่ออก Release ส่วน Pull Request จะรันแค่เทสต์กับ build

| ข้อความ commit | เลขเวอร์ชันที่เพิ่ม |
| :--- | :--- |
| `feat!:` หรือมี `BREAKING CHANGE:` | major เช่น v1.2.3 เป็น v2.0.0 |
| `feat:` | minor เช่น v1.2.3 เป็น v1.3.0 |
| อื่น ๆ | patch เช่น v1.2.3 เป็น v1.2.4 |

ไฟล์ใน Release: APK สำหรับ Android และเอกสาร PDF

APK ใช้ API ที่ `http://10.0.2.2:8080` ซึ่งเปิดได้เฉพาะใน Android Emulator ถ้าจะใช้กับมือถือจริง ให้ตั้ง repository variables ชื่อ `API_BASE_URL` และ `WEB_BASE_URL` เป็นที่อยู่แบบ `https://` ส่วน `SUPPORT_EMAIL` และค่า `FIREBASE_...` ในตารางข้างบนตั้งที่เดียวกันได้

### แจ้งเตือนถึงเครื่อง

ถ้าไม่ตั้งค่า แอปใช้งานได้ปกติ แต่จะไม่มีสวิตช์แจ้งเตือนในหน้าตั้งค่า

1. สร้างโปรเจกต์ใน [Firebase Console](https://console.firebase.google.com) แล้วเพิ่มแอป Android ชื่อแพ็กเกจ `com.housetoyou.bfproperty`
2. เปิดไฟล์ `google-services.json` ที่ได้มา แล้วนำค่าไปตั้งเป็น repository variables (ไม่ต้องวางไฟล์นี้ใน repository)

   | Variable | ค่าใน `google-services.json` |
   | :--- | :--- |
   | `FIREBASE_API_KEY` | `client[0].api_key[0].current_key` |
   | `FIREBASE_APP_ID` | `client[0].client_info.mobilesdk_app_id` |
   | `FIREBASE_SENDER_ID` | `project_info.project_number` |
   | `FIREBASE_PROJECT_ID` | `project_info.project_id` |

3. ตั้ง `FCM_SERVICE_ACCOUNT_FILE` ที่ฝั่ง API ให้เป็นโปรเจกต์เดียวกัน ตามเอกสาร Deploy ของ BF-property

บน iOS ต้องเพิ่ม Push Notifications ใน Xcode และใส่ APNs key ใน Firebase ก่อน จึงจะแจ้งเตือนได้

### เซ็น APK ด้วย key ของตัวเอง

ถ้ายังไม่ตั้งค่า APK จะเซ็นด้วย debug key ที่สร้างใหม่ทุกครั้ง จึงติดตั้งทับเวอร์ชันเก่าไม่ได้ ตั้งค่าครั้งเดียวดังนี้

1. สร้าง key แล้วตั้งรหัสผ่านตามที่ถาม

   ```bash
   keytool -genkeypair -v -keystore release.jks -storetype PKCS12 -alias bfproperty -keyalg RSA -keysize 4096 -validity 10000
   ```

2. เพิ่ม secrets ที่ **Settings > Secrets and variables > Actions** ของ repository

   | Secret | ค่า |
   | :--- | :--- |
   | `ANDROID_KEYSTORE_BASE64` | ผลจาก `base64 -w0 release.jks` (macOS ใช้ `base64 -i release.jks`) |
   | `ANDROID_KEYSTORE_PASSWORD` | รหัสผ่านที่ตั้งในข้อ 1 |
   | `ANDROID_KEY_ALIAS` | `bfproperty` |

3. สำรอง `release.jks` และรหัสผ่านไว้ในที่ปลอดภัยนอก repository ถ้าทำหาย จะออกอัปเดตให้แอปที่ติดตั้งไปแล้วไม่ได้อีก

ถ้าจะ build บนเครื่องตัวเอง ให้วาง `release.jks` ไว้ใน `android/` แล้วสร้าง `android/key.properties` ที่มี `storeFile=release.jks`, `storePassword`, `keyAlias` และ `keyPassword`

ผู้ที่ติดตั้ง APK แบบ debug key ไว้ ต้องลบแอปเดิมหนึ่งครั้งก่อนลงตัวที่เซ็นด้วย key จริง

## เอกสารประกอบ

| เอกสาร | Markdown | PDF |
| :--- | :--- | :--- |
| ภาพรวมโปรเจค | [README.md](README.md) | [BF-property-Mobile-README-TH.pdf](docs/BF-property-Mobile-README-TH.pdf) |
| คู่มือผู้ใช้ | [USER_MANUAL.md](docs/USER_MANUAL.md) | [BF-property-Mobile-User-Manual-TH.pdf](docs/BF-property-Mobile-User-Manual-TH.pdf) |
| เอกสารเทคนิค | [TECHNICAL_DOCS.md](docs/TECHNICAL_DOCS.md) | [BF-property-Mobile-Technical-Docs-TH.pdf](docs/BF-property-Mobile-Technical-Docs-TH.pdf) |

## ประวัติเวอร์ชัน

| เวอร์ชัน | การเปลี่ยนแปลงหลัก |
| :--- | :--- |
| v2.9 | แจ้งเตือนถึงเครื่อง, ลบบัญชี, ยืนยันว่าประกาศยังว่าง, ตั้งรหัสผ่านใหม่จากลิงก์ในอีเมล |
| v2.5 | เครื่องคิดเงิน 4 โหมด, ค้นตามสถานีรถไฟฟ้าและจัดกลุ่มหมุด, QR โบรชัวร์, ประวัติราคา, รีวิวนายหน้า, Agent CRM, Floating Pill Navbar |
| v2.4 | แชร์ไปโซเชียล, อัตราดอกเบี้ยธนาคารไทยแบบตั้งค่าได้ |
| v2.3 | แชทแบบ rich, บล็อกและรายงานผู้ใช้, แจ้งเตือนแชท, โปรไฟล์นายหน้า, Featured badge, ทัวร์ 360° |
| v2.2 | แชทผู้ซื้อกับผู้ขายผ่าน WebSocket |
| v2.1 | ฟอร์มลงประกาศครบเท่าเว็บ, ค้นหาบนแผนที่, เปรียบเทียบ, นัดดูทรัพย์, หน้า Admin, ปรับความปลอดภัยตาม MASVS, CI |
| v1 (`v1-legacy`) | เวอร์ชัน Flutter เดิม |

## โปรเจคที่เกี่ยวข้อง

- [BF-property](https://github.com/MonDevx2/BF-property): REST API (Rust + PostgreSQL) และเว็บ Next.js ที่แอปนี้เชื่อมต่อ

## สัญญาอนุญาต

โค้ดเผยแพร่ภายใต้ [MIT License](LICENSE) ภาพประกอบทั้งหมดเป็นภาพเวกเตอร์ที่สร้างขึ้นเอง ฟอนต์ LINE Seed Sans TH เป็นลิขสิทธิ์ของ LINE Corporation ภายใต้ SIL Open Font License 1.1
