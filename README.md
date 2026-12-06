# OBCREW Partner Application 🚗🔧

[![Flutter](https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/State-Riverpod%203.4-blueviolet)](https://riverpod.dev)
[![Platform](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web-brightgreen)](https://flutter.dev/multi-platform)
[![CI](https://github.com/obrive-industries/OBCREW-APP/actions/workflows/android_ci.yml/badge.svg)](https://github.com/obrive-industries/OBCREW-APP/actions/workflows/android_ci.yml)

The official **OBCREW Partner Application** by Obrive Industries, designed for professional **Driver Partners** and **Mechanic Partners**. The platform provides automated KYC verification, real-time dispatching, live telemetry dashboards, earnings analytics, and trip management.

---

## 📱 Table of Contents

- [Overview & Capabilities](#-overview--capabilities)
- [Key Features & Flow](#-key-features--flow)
  - [App Onboarding & Authentication](#1-app-onboarding--authentication)
  - [4-Step KYC Verification](#2-4-step-kyc-verification)
  - [Driver & Mechanic Dashboard](#3-driver--mechanic-dashboard)
  - [Jobs & Real-Time Dispatch](#4-jobs--real-time-dispatch)
  - [My Trips, Earnings & Profile](#5-my-trips-earnings--profile)
- [Tech Stack & Architecture](#-tech-stack--architecture)
- [Project Structure](#-project-structure)
- [Environment Configuration](#-environment-configuration)
- [Getting Started](#-getting-started)
- [Testing & Quality Assurance](#-testing--quality-assurance)
- [CI/CD & Deployment](#-cicd--deployment)

---

## 🌟 Overview & Capabilities

OBCREW connects on-demand drivers and automotive mechanics with passengers and vehicle owners across India. The app is engineered with:
- **Dual Partner Roles**: Tailored interfaces and document requirements for Drivers (one-way, round trip, hourly, outstation) and Mechanics (general service, breakdown, diagnostics, repairs).
- **Clean Architecture**: Strict separation of concerns across Domain, Data, State (Riverpod), and Presentation layers.
- **Production-Ready Telemetry**: Built with real-time reactive streams ready to connect with WebSockets, REST APIs, or Server-Sent Events.
- **Multi-Device Responsiveness**: Thoroughly tested across viewports ranging from 320dp compact mobile screens to tablets.

---

## 🚀 Key Features & Flow

### 1. App Onboarding & Authentication
- **3-Slide Brand Onboarding**: Interactive slides covering **DRIVE**, **FIX**, and **MOVE** with smooth page indicators.
- **Modern Login Screen**:
  - Continue with **Google** (custom 4-color brand vector).
  - Continue with **Apple ID**.
  - Continue with **Mobile Number** (Indian `+91` code input).
  - Traditional **Email** address sign-in.
  - Interactive terms of service and privacy policy links.

### 2. 4-Step KYC Verification
- **Step 1: Choose Partner Type** — Select between *"I'M A DRIVER"* and *"I'M A MECHANIC"* with permanent role lock protection.
- **Step 2: Let's Get to Know You** — Profile details (Full Name, Email, Phone, City, State) with an *"Information is safe with OBCREW"* trust banner and quick role change link.
- **Step 3: Verify Your Documents** — Upload mandatory documents:
  - **Aadhaar Card** (front & back)
  - **PAN Card** (front & back)
  - **Driving License** (or Mechanic Certification)
  - **Bank Account** (cancelled cheque or passbook)
  - **Profile Photo**
  - Integrated modal supporting direct camera capture or photo gallery selection.
- **Step 4: Verification In Progress** — *"Welcome to OBCREW 👏"*, 24-48 hours turnaround estimate, 4-stage mini stepper (`Submitted` ➔ `Under Review` ➔ `Verification In Progress` ➔ `Approval Pending`), checklist, and support access.

### 3. Driver & Mechanic Dashboard
- **Profile Header**: Driver avatar, dynamic time-of-day greeting (`Good Morning / Afternoon / Evening`), 4.8★ rating, lifetime trips, and instant `Online` / `Offline` dispatch toggle.
- **Earnings Hero Card**: Live telemetry displaying `Total Earnings` (with privacy eye toggle to mask `₹ ••••••`), trips count, weekly earnings, and quick wallet access.
- **Milestone Gamification**: Target bonus banner with visual progress bar (`15/20` trips to earn extra bonus).
- **Today's Overview**: 4 responsive metric cards:
  - Completed Trips (with `% vs yesterday` delta).
  - Online Time duration.
  - Daily Earnings.
  - Partner Rating.
- **Hero Dispatch Banner**: 3D perspective city & vehicle graphic with full-width `Go Online` button.
- **Quick Actions & Referral**: Shortcuts for Vehicle/Tools, Service Areas, Earnings, Incentives, Help Center, and Refer & Earn bonus banner.

### 4. Jobs & Real-Time Dispatch
- **Job Request Header**: Live incoming dispatch card (`One Way Trip` / `Breakdown Assistance`).
- **Countdown Timer**: 25-second auto-decline countdown with visual timer pill.
- **Map Container**: Dedicated 270px rounded container ready for direct Google Maps integration.
- **Trip Estimates**: 3-column breakdown of **Estimated Fare**, **Distance**, and **Estimated Time**.
- **Ride Specifications**: Vehicle type, passenger count, trip type, and payment method (Cash/Online).
- **Interactive Actions**: `DECLINE` (*See other requests*) and `ACCEPT TRIP` (*Start earning* triggers navigation to pickup point).

### 5. My Trips, Earnings & Trip Completed Screens
- **My Trips Tab**:
  - **4 Filter Tabs**: Smooth navigation across **All Trips**, **Upcoming**, **Completed**, and **Cancelled** with active teal indicator.
  - **4 Telemetry Metrics**: Real-time counters for Total Trips (↗ 20% vs last month), Completed (↗ 96% Success rate), Upcoming (Next: 10:30 AM), and Cancelled (↘ 1.8% vs last month) with 3D isometric cube icons.
  - **Milestone Incentive Banner**: Deep teal banner with weekly progress, trophy graphic, and extra bonus tracker.
  - **Grouped Date Route Cards**: Pickup & drop route points, vehicle category (`One Way - Sedan`), formatted fare (`₹ 1,250.00`), status pill badges, and direct navigation to full ride details upon tap.
  - **Bottom Support Desk**: Dedicated 24/7 partner helpline and live support chat modal.

- **Dedicated Trip Completed Screen**:
  - **Hero Celebration**: 3D vehicle platform graphic with partner avatar, greeting, and earned amount badge.
  - **Route & Trip ID**: Route points, dedicated map thumbnail container, copyable Trip ID pill (`OBCREW264`), timestamp, and category badge.
  - **4-Metric Ride Summary**: Distance (`114 Km`), Duration (`2h 15m`), Fare (`1,250`), and Payment mode (`Cash`).
  - **Earnings Breakdown**: Trip Fare, Platform Fee deductions, and Net Earned calculation.
  - **Helpful Actions & Rating**: Experience rating widget, Invoice Download, Help Center, Save Location, and Issue Reporting.

- **Earnings Tab**:
  - **3-Column Summary Card**: Estimated Fare with direct `Withdraw` modal button, Total Earning, and This Week earnings.
  - **Timeframe Selector**: Interactive tabs for **Daily**, **Weekly**, **Monthly**, and **Yearly** performance.
  - **Date Range Navigator**: Interactive week switching with dynamic bar chart visualizations.
  - **Recent Transactions Log**: Credit & debit transaction stream with interactive transaction details modal and receipt download.

- **Profile Tab**:
  - **Brand Header**: `OBCREW` title logo with notification center action.
  - **Profile Hero Card**: Avatar with floating camera update badge, partner greeting (`Nikhil Pathak 👋`), Partner ID (`OBPDRV12856`), and 3-stat pill row (`★ 4.8 (235 Trips)`, `Gold Partner Level`, `2+ Years Experience Level`).
  - **Unified 4-Column Telemetry Card**: Real-time stats with actionable shortcuts:
    - `114 Km` Wallet Balance (➔ `Withdraw` shortcut)
    - `28` Total Trips (➔ `View Trips` shortcut)
    - `4.8` Ratings (➔ `View Reviews` shortcut)
    - `100%` Completion (➔ `View Stats` shortcut)
  - **Verification & Settings Menu**: `Personal Information` (Verified ✓), `Documents` (Verified ✓), `Bank Account` (`•••• 2567`), `Earning & Payouts`, `Notifications`, `Help & Support`, and `Safety Center`.
  - **Full-Width Logout**: Rounded red outlined button with session invalidation confirmation.
  - **Home Screen "View Profile" Deep-Link**: Seamlessly switches from the home dashboard directly to the Profile tab.

---

## 🛠 Tech Stack & Architecture

| Layer | Technology | Details |
| :--- | :--- | :--- |
| **Framework** | Flutter 3.47+ / Dart 3.13+ | Cross-platform compiled native binaries |
| **State Management** | Flutter Riverpod 3.4.3 | `Notifier` & `NotifierProvider` reactive state |
| **Secure Storage** | `flutter_secure_storage: ^11.0.0` | Hardware-backed keystore/keychain token encryption |
| **Local Cache** | `shared_preferences: ^2.5.5` | Lightweight app configuration and session flags |
| **Network & REST** | `http: ^1.6.0`, `flutter_dotenv: ^6.0.1` | REST endpoints loaded from `.env` |
| **Maps & GPS** | `google_maps_flutter: ^2.18.0`, `geolocator: ^14.0.3` | Live GPS tracking and map rendering |
| **Permissions** | `permission_handler: ^13.0.1` | Runtime permissions for Camera & Location |
| **Typography** | Microgramma Extended & Michroma | Custom fonts bundled in `assets/fonts/` |
| **Vector Graphics** | `flutter_svg: ^2.3.0` | Scalable brand icon rendering |

---

## 📂 Project Structure

```
lib/
├── core/
│   ├── constants/           # Core constants & asset paths
│   ├── network/             # Network clients & error interceptors
│   ├── theme/               # AppColors (Deep Teal #00392F, Mint #28B79B)
│   ├── utils/               # Formatting utilities (currency, date, duration)
│   └── widgets/             # Reusable widgets (BottomNav, KycHeader, Badges)
├── domain/
│   ├── entities/            # Immutable data entities (DriverDashboardData, KycDocument)
│   └── repositories/        # Abstract repository contracts (DashboardRepository)
├── data/
│   ├── datasources/         # Remote & local data sources
│   ├── models/              # DTOs & JSON serialization models
│   └── repositories/        # Repository implementations (MockDashboardRepository)
├── providers/               # Riverpod notifiers (dashboardProvider, partnerSelectionProvider)
├── screens/
│   ├── splash_screen/       # Launch screen
│   ├── app_onboarding/      # 3-slide introduction
│   ├── auth/                # Login screen (Google, Apple, Phone, Email)
│   ├── onboarding_kyc/      # 4-step partner verification flow
│   ├── home/                # Main telemetry dashboard & shell navigation
│   ├── jobs/                # Dispatch request & navigation screen
│   ├── my_trips/            # Trip history & receipt viewer
│   ├── earnings/            # Payouts, charts & bank withdrawal
│   └── profile/             # Partner profile & account settings
└── main.dart                # Application entrypoint & dependency bootstrap
```

---

## ⚙️ Environment Configuration

Create a `.env` file in the root directory (copied from `.env.example`):

```bash
cp .env.example .env
```

Define your backend URL and Google Maps API key:

```env
# OBCREW Environment Variables
OBPARK_API_BASE_URL=https://ob-park-backend.onrender.com
MAPS_API_KEY=YOUR_GOOGLE_MAPS_API_KEY_HERE
```

---

## 🏁 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (v3.24.0 or higher)
- [Android Studio](https://developer.android.com/studio) / [Xcode](https://developer.apple.com/xcode/)
- Java Development Kit (JDK 17)

### Installation
1. Clone the repository:
   ```bash
   git clone https://github.com/obrive-industries/OBCREW-APP.git
   cd OBCREW-APP
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run static analysis:
   ```bash
   flutter analyze
   ```

4. Launch the application:
   ```bash
   flutter run
   ```

---

## 🧪 Testing & Quality Assurance

The codebase includes comprehensive unit, widget, and multi-device responsiveness tests:

```bash
# Execute all automated test suites
flutter test
```

### Verified Test Suites:
- `test/widget_test.dart` — Full end-to-end user onboarding flow, Step 1 through Step 4 KYC, and dashboard tab navigation.
- `test/login_screen_test.dart` — Verification of Google, Apple, and Mobile Phone auth components and email validation.
- `test/app_onboarding_test.dart` — Slide progression, Skip and Get Started navigation handlers.
- `test/dashboard_realtime_test.dart` — Real-time telemetry streams, dispatch toggle, earnings privacy masking, and JSON serialization.
- `test/verify_documents_responsive_test.dart` — Zero-overflow verification across 6 screen sizes (320x640, 360x740, 375x812, 390x844, 412x915, 768x1024).

---

## 🚢 CI/CD & Deployment

Automated pipelines configured via **GitHub Actions** (`.github/workflows/`):
- **Continuous Integration (`android_ci.yml`)**: Runs on every push and pull request. Validates dependencies, executes `flutter test`, runs `flutter analyze`, and builds debug APKs.
- **Automated Release (`android_release.yml`)**: Triggers when `version` in `pubspec.yaml` is incremented. Automatically compiles signed production APKs (`app-release.apk`) and Android App Bundles (`app-release.aab`), generates git release tags, and publishes GitHub releases.

---

## 📄 License & Attribution

Copyright © 2026 **Obrive Industries**. All rights reserved. Private and proprietary.
