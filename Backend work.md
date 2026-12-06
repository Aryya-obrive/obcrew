# OBCREW Partner Application — Developer Architecture & Complete API Engineering Documentation

> **Target Audience:** Future Lead Engineers, Mobile Developers, Backend Engineers, and Technical Stakeholders  
> **System Scope:** OBCREW Partner Application (Driver & Mechanic Platform Ecosystem)  
> **Framework & Technologies:** Flutter (Dart 3.x), Riverpod 3.x, Clean Architecture, REST API (Render Cloud), Socket.IO (`ob-park-backend` & `obpark-maps`), Firebase Authentication (Core, Phone Auth, Google Sign-In), Google Maps Platform SDK, Geolocator, FlutterSecureStorage, SharedPreferences.  
> **Backend Environments:** `https://ob-park-backend.onrender.com` (Core REST + Notifications WS) | `https://obpark-maps.onrender.com` (Live GPS `/location` WS + `/routing/directions`)  
> **Database:** PostgreSQL on Render + Redis GEO (`obpark-maps`)  
> **Android Package Identifier:** `obcrew.app` | **Shared Firebase Project:** `obpark-21`  
> **Last Updated:** December 2, 2026 (Covers Modules 1–6, Phase 3A Maps/Nav, Phase 4A/4B/4C, Real-Time Socket.IO Dispatch, Session/Active-Job Persistence & Location Enforcement)

---

## 1. System Architecture Overview

The **OBCREW Partner Application** is engineered strictly under **Clean Architecture** and **Domain-Driven Design (DDD)** principles, decoupled through **Riverpod** for declarative, reactive state management. The application powers two distinct operational partner platforms inside a single codebase:
1. **Driver Partner Suite:** Live trip dispatches, turn-by-turn navigation, geofence boundaries, arrival, OTP verification, trip completion, and financial earnings telemetry.
2. **Mechanic Partner Suite:** Roadside emergency assistance, customer intake telephone access, parts & labor itemized repair quotes, incident dispute filing, and service progress tracking.

```mermaid
flowchart TD
    subgraph Presentation ["Presentation Layer (lib/screens/)"]
        UI["UI Screens & Interactive Modals"]
        Consumer["ConsumerWidget / ConsumerStatefulWidget"]
    end

    subgraph StateLayer ["State Layer (lib/providers/)"]
        Notifier["StateNotifier / Notifier (e.g. AuthNotifier, BookingNotifier, EarningsNotifier)"]
        State["Immutable UI State"]
    end

    subgraph DomainLayer ["Domain Layer (lib/domain/)"]
        Contracts["Repository Contracts (Interfaces)"]
        Entities["Immutable Domain Entities & Models"]
    end

    subgraph DataLayer ["Data Layer (lib/data/)"]
        HttpRepos["HTTP Repositories (REST API Clients)"]
        FirebaseServices["Firebase SDK (Auth, Phone, Google)"]
        LocalStorage["Dual-Storage Bridge (SecureStorage + SharedPreferences)"]
        QuoteCache["QuotePersistenceService (SharedPreferences Cache)"]
    end

    subgraph CloudLayer ["Backend & Cloud Infrastructure"]
        RenderBackend["Obrive Render REST Backend (PostgreSQL)"]
        FirebaseCloud["Firebase Auth / Google Cloud (obpark-21)"]
    end

    UI --> Consumer
    Consumer --> Notifier
    Notifier --> State
    Notifier --> Contracts
    Contracts --> Entities
    HttpRepos -.->|Implements| Contracts
    HttpRepos --> LocalStorage
    HttpRepos --> RenderBackend
    HttpRepos --> FirebaseServices
    FirebaseServices --> FirebaseCloud
    QuoteCache --> LocalStorage
    Notifier --> QuoteCache
```

### Core Architectural Principles
* **Decoupled Layer Separation:** UI presentation widgets never execute raw HTTP calls or directly touch device storage. Everything flows through Riverpod notifiers invoking abstract repository contracts (`lib/domain/repositories/`).
* **Zero-Friction Mock-to-Live Migration:** All business modules adhere to abstract contracts. Swapping a mock repository with a live HTTP implementation requires changing exactly 1 line in the respective provider.
* **Dual-Storage Session Bridge:** Solves platform and Web sandboxing differences where `FlutterSecureStorage` can return `null` during browser development. The app maintains a synchronized dual-read/write between `FlutterSecureStorage` (AES-256 hardware keystore on Android/iOS) and `SharedPreferences`.
* **Dynamic Role Shell Isolation:** Dynamic runtime role switching between `DRIVER` and `MECHANIC` through `MainShellScreen`, driving specialized bottom navigation bars, custom dashboards, and metrics headers without state cross-contamination.
* **Synchronous 0ms Modal Pattern:** Interactive modal sheets (such as customer contact and quote estimates) open immediately in 0ms using in-memory cached state while background HTTP requests verify details asynchronously, avoiding UI freeze.
* **Persistent Offline Hydration:** Entities not persisted across backend list refreshes (such as submitted repair quotation results) are stored in local `SharedPreferences` and auto-hydrated on every booking load.

---

## 2. Master Screen-to-API Architecture & Implementation Matrix

| UI Screen / Modal | User Trigger | Repository & Method | Implementation File & Line Range | Backend API Endpoint | HTTP Method & Auth |
|:---|:---|:---|:---|:---|:---|
| **`SplashScreen`** | Cold start session restoration | `HttpAuthRepository.restoreSession()`, `getCrewProfile()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | `/crew/profile/me`<br/>`/auth/refresh` | `GET` (Bearer)<br/>`POST` (Public) |
| **`LoginScreen`** | Returning user phone submit | `HttpAuthRepository.sendWhatsAppOtp()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | `/auth/whatsapp/send-otp` | `POST` (Public) |
| **`LoginScreen`** | User email/password submit | `HttpAuthRepository.loginWithEmailPassword()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | Firebase Auth $\rightarrow$<br/>`/auth/login` | SDK $\rightarrow$<br/>`POST` (Public) |
| **`LoginScreen`** | Google Sign-In | `HttpAuthRepository.loginWithGoogle()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | Google OAuth $\rightarrow$<br/>`/auth/login` | SDK $\rightarrow$<br/>`POST` (Public) |
| **`WhatsAppOtpBottomSheet`** | 6-digit WhatsApp OTP submit | `HttpAuthRepository.verifyWhatsAppOtp()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | `/auth/whatsapp/verify-otp` | `POST` (Public) |
| **`WhatsAppOtpBottomSheet`** | SMS OTP fallback | `HttpAuthRepository.verifyFirebasePhoneOtp()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | Firebase $\rightarrow$<br/>`/auth/login` | SDK $\rightarrow$<br/>`POST` (Public) |
| **`ChoosePartnerTypeScreen`** | Select Driver/Mechanic | `HttpAuthRepository.loginWithMobile()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | `/auth/login` | `POST` (Public) |
| **`ChoosePartnerTypeScreen`** | Service type creation | `HttpAuthRepository.initCrewProfile()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | `/crew/profile` | `POST` (Bearer) |
| **`PartnerProfileDetailsScreen`** | Basic info form submit | `HttpAuthRepository.updateBasicInfo()` | [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart) | `/profile` (Primary)<br/>`/crew/profile/basic-info` | `PATCH` (Bearer)<br/>`PATCH` (Bearer) |
| **`VerifyDocumentsScreen`** | KYC document upload (single / batch) | `HttpKycRepository.uploadDocument()` / `uploadMultipleDocuments()` | [lib/data/repositories/http_kyc_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_kyc_repository.dart) | `/crew/documents/upload`<br/>`/crew/documents/upload-multiple` | `POST` (Multipart/Bearer) |
| **`VerifyDocumentsScreen`** | Bank account details | `HttpKycRepository.updateBankDetails()` | [lib/data/repositories/http_kyc_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_kyc_repository.dart) | `/crew/bank-details` | `POST` (Bearer) |
| **`ProfileTabScreen`** | View/edit profile & avatar | `HttpProfileRepository.getProfile()`, `updateProfile()`, `updateAvatar()` | [lib/data/repositories/http_profile_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_profile_repository.dart) | `/crew/profile/me`, `/profile`<br/>`/profile/photo` | `GET`, `PATCH` (Bearer)<br/>`GET`, `PATCH`, `DELETE` |
| **`HomeScreen` / `MechanicHomeScreen`** | Duty toggle switch (Online/Offline) + GPS gate | `LocationPermissionHelper.ensureLocationReady()` → `HttpDutyRepository.toggleDutyStatus()` | [lib/data/repositories/http_duty_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_duty_repository.dart) | `/crew/duty-status`<br/>`crew:go_offline` (`obpark-maps`) | `PATCH` (Bearer)<br/>Socket.IO `/location` |
| **`MainShellScreen`** | Real-time job alerts & GPS pings | `CrewSocketCoordinator` (`CrewNotificationSocketService`, `CrewLocationSocketService`) | [lib/providers/socket_provider.dart](file:///d:/wed%20dev/OBCrew/lib/providers/socket_provider.dart) | `notification:alert` (`NEW_JOB_OFFER`)<br/>`crew:location_ping` | Socket.IO `/` (Bearer)<br/>Socket.IO `/location` |
| **`NotificationsScreen`** | Notification inbox list & Read All | `HttpNotificationRepository.getNotifications()`, `markAllAsRead()` | [lib/data/repositories/http_notification_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_notification_repository.dart) | `/notifications`<br/>`/notifications/read-all` | `GET` (Bearer)<br/>`PATCH` (Bearer) |
| **`JobsScreen` / `MechanicJobsScreen`** | Active & history bookings load | `HttpBookingRepository.getMyBookings()`, `getBookingById()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/bookings/my`, `/bookings/:id` | `GET` (Bearer) |
| **`JobInteractiveMapWidget`** | In-app road polyline & ETA | `RoutingService.fetchDirections()` | [lib/data/services/routing_service.dart](file:///d:/wed%20dev/OBCrew/lib/data/services/routing_service.dart) | `/routing/directions` (`obpark-maps`) | `GET` (Query params) |
| **`JobsScreen` / `MechanicJobsScreen`** | Accept dispatched request | `HttpBookingRepository.acceptBooking()` / `acceptMechanicJob()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/bookings/:id/accept` (`DRIVER`)<br/>`/mechanic/dispatch/:id/accept` (`MECHANIC`) | `POST` (Bearer) |
| **`JobsScreen` / `MechanicJobsScreen`** | Partner marks arrived at pickup | `HttpBookingRepository.arriveAtPickup()` / `arriveMechanicAtSite()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/bookings/:id/arrive` (`DRIVER`)<br/>`/mechanic/dispatch/:id/arrive` (`MECHANIC`) | `POST` (Bearer) |
| **`JobsScreen` / `MechanicJobsScreen`** | Enter customer 4-digit OTP | `HttpBookingRepository.startBooking()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/bookings/:id/start` | `POST` (Bearer) |
| **`JobsScreen` / `MechanicJobsScreen`** | Complete trip / service | `HttpBookingRepository.completeBooking()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/bookings/:id/complete` | `POST` (Bearer) |
| **`BookingCancelBottomSheet`** | Cancel job with reason code | `HttpBookingRepository.cancelBooking()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/bookings/:id/cancel` | `POST` (Bearer) |
| **`CustomerRatingBottomSheet`** | Post-trip star rating & review | `HttpBookingRepository.rateCustomer()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/bookings/:id/crew-rate` | `POST` (Bearer) |
| **`ReportIncidentBottomSheet`** | Submit / lookup dispute / incident | `HttpBookingRepository.reportIncident()`, `getIncidentById()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/bookings/:id/incident`<br/>`/incidents/:id` | `POST` (Bearer)<br/>`GET` (Bearer) |
| **`MechanicContactBottomSheet`** | View customer phone & intake | `HttpBookingRepository.getMechanicCustomerContact()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/mechanic/intake/contact/:id` | `GET` (Bearer) |
| **`MechanicQuoteBottomSheet`** | Itemized quote submission | `HttpBookingRepository.submitMechanicQuote()` | [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart) | `/mechanic/quote/:id/submit` | `POST` (Bearer) |
| **`EarningsTabScreen`** | Wallet balances & history | `HttpEarningsRepository.getEarnings()` | [lib/data/repositories/http_earnings_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_earnings_repository.dart) | `/crew/wallet`<br/>`/crew/wallet/history` | `GET` (Bearer)<br/>`GET` (Bearer) |

---

## 3. Detailed Module-by-Module Technical Specifications

### Module 1: Authentication, Startup Routing & Profile Initialization
* **Domain Models:** [lib/domain/entities/auth/auth_models.dart](file:///d:/wed%20dev/OBCrew/lib/domain/entities/auth/auth_models.dart)
* **Repository Implementation:** [lib/data/repositories/http_auth_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_auth_repository.dart)
* **Provider:** [lib/providers/auth_provider.dart](file:///d:/wed%20dev/OBCrew/lib/providers/auth_provider.dart)

#### 1. Startup JWT Token Expiration & Keystore Protection
- **Problem Solved:** On Android cold restarts, encrypted shared preferences occasionally threw `KeyStoreException`, and expired tokens caused immediate 401s on the home screen.
- **Solution:** 
  - `FlutterSecureStorage` configured with `aOptions: AndroidOptions(encryptedSharedPreferences: true, resetOnError: true)`.
  - `_isTokenExpired(token)` checks JWT `exp` timestamp in 0ms on startup. If expired, automatically rotates via `POST /auth/refresh`. If refresh token is expired, routes safely to `LoginScreen`.

#### 2. Deferred Role Binding
- **Endpoint:** `POST /auth/login`
- **Payload:**
  ```json
  {
    "firebaseIdToken": "mock-token-6666622222",
    "targetRole": "MECHANIC"
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "success": true,
    "accessToken": "eyJhbGciOi...",
    "refreshToken": "eyJhbGciOi...",
    "user": {
      "id": "c210de23-...",
      "role": "MECHANIC",
      "kycStatus": "APPROVED"
    }
  }
  ```

---

### Module 2: Partner Duty Status, Heartbeat & Notifications Inbox
* **Domain Models:** [lib/domain/entities/duty_models.dart](file:///d:/wed%20dev/OBCrew/lib/domain/entities/duty_models.dart), [lib/domain/entities/notification_models.dart](file:///d:/wed%20dev/OBCrew/lib/domain/entities/notification_models.dart)
* **Repositories:** [lib/data/repositories/http_duty_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_duty_repository.dart), [lib/data/repositories/http_notification_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_notification_repository.dart)
* **Providers:** [lib/providers/duty_provider.dart](file:///d:/wed%20dev/OBCrew/lib/providers/duty_provider.dart), [lib/providers/notification_provider.dart](file:///d:/wed%20dev/OBCrew/lib/providers/notification_provider.dart)

#### 1. Duty Toggle Switch
- **Endpoint:** `PATCH /crew/duty-status`
- **Payload:** `{"isOnline": true}` or `{"isOnline": false}`
- **Response (200 OK):**
  ```json
  {
    "success": true,
    "isOnline": true,
    "updatedAt": "2026-11-27T06:00:00.000Z"
  }
  ```

#### 2. GPS Telemetry Heartbeat
- **Endpoint:** `POST /crew/location`
- **Payload:**
  ```json
  {
    "latitude": 19.0596,
    "longitude": 72.8295,
    "heading": 180.0,
    "speed": 0.0
  }
  ```

#### 3. Notifications Inbox & Read Receipts
- **Fetch Notifications:** `GET /notifications`
- **Mark Single Read:** `PATCH /notifications/:id/read`
- **Mark All Read:** `PATCH /notifications/read-all`

---

### Module 3: End-to-End Booking Lifecycle State Machine
* **Domain Models:** [lib/domain/entities/booking_models.dart](file:///d:/wed%20dev/OBCrew/lib/domain/entities/booking_models.dart)
* **Repository Implementation:** [lib/data/repositories/http_booking_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_booking_repository.dart)
* **Provider:** [lib/providers/booking_provider.dart](file:///d:/wed%20dev/OBCrew/lib/providers/booking_provider.dart)

The booking state transitions sequentially:
`PENDING / DISPATCHED` $\rightarrow$ `ACCEPTED` $\rightarrow$ `ARRIVED` $\rightarrow$ `IN_PROGRESS` $\rightarrow$ `COMPLETED`.

```mermaid
stateDiagram-v2
    [*] --> PENDING: Dispatch from Customer
    PENDING --> ACCEPTED: POST /bookings/:id/accept
    ACCEPTED --> ARRIVED: POST /bookings/:id/arrive
    ARRIVED --> IN_PROGRESS: POST /bookings/:id/start (Customer OTP)
    IN_PROGRESS --> COMPLETED: POST /bookings/:id/complete
    
    PENDING --> CANCELLED: POST /bookings/:id/cancel
    ACCEPTED --> CANCELLED: POST /bookings/:id/cancel
    ARRIVED --> CANCELLED: POST /bookings/:id/cancel
```

#### 1. Fetch History & Active Bookings
- **Endpoint:** `GET /bookings/my`
- **Response:** Returns list of partner bookings. The most recent active booking (`status.isActive`) is automatically promoted to `activeBookingProvider`.

#### 2. Accept Booking
- **Endpoint:** `POST /bookings/:id/accept`
- **Conflict Handling:** Returns `409 Conflict` if another crew partner accepted first.

#### 3. Arrive at Pickup
- **Endpoint:** `POST /bookings/:id/arrive`
- **Response:** Updates status to `ARRIVED`.

#### 4. Verify Customer OTP & Start Job
- **Endpoint:** `POST /bookings/:id/start`
- **Payload:** `{"otp": "1234"}`
- **Security Check:** Validates customer's 4-digit OTP. Returns `400 Bad Request` if invalid.

#### 5. Complete Job & Trigger Earnings
- **Endpoint:** `POST /bookings/:id/complete`
- **Side Effect:** Automatically creates wallet earning record in backend PostgreSQL database, refreshes wallet telemetry, and routes to `TripCompletedScreen`.

---

### Module 4: Wallet, Financial Earnings & 60 FPS Graph Telemetry
* **Domain Models:** [lib/domain/entities/earnings_models.dart](file:///d:/wed%20dev/OBCrew/lib/domain/entities/earnings_models.dart)
* **Repository:** [lib/data/repositories/http_earnings_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/http_earnings_repository.dart)
* **Provider:** [lib/providers/earnings_provider.dart](file:///d:/wed%20dev/OBCrew/lib/providers/earnings_provider.dart)
* **UI:** [lib/screens/earnings/earnings_tab_screen.dart](file:///d:/wed%20dev/OBCrew/lib/screens/earnings/earnings_tab_screen.dart)

#### 1. Wallet Balances & Job History
- **Endpoints:** `GET /crew/wallet` and `GET /crew/wallet/history`
- **Response Structure (`/crew/wallet`):**
  ```json
  {
    "pendingBalance": 212.50,
    "pendingJobCount": 1,
    "totalPaidOut": 0.00,
    "lifetimeEarnings": 1275.00,
    "bankAccountMasked": "•••• •••• 9012"
  }
  ```

#### 2. Instant 60 FPS Telemetry In-Memory Caching
- **Problem Solved:** Tapping "Daily", "Weekly", "Monthly", "Yearly" or `<` / `>` previously awaited 2 HTTP calls per click, causing 1.5–2s screen lag.
- **Solution:** `HttpEarningsRepository` caches `_cachedHistory` and `_cachedWallet` in memory. `getCachedEarnings()` recalculates chart data points in 0ms synchronously. Switching tabs or dates is instant and smooth at 60 FPS.

---

### Module 5: Quality Loop & Incident Reporting
* **Domain Models:** [lib/domain/entities/booking_models.dart](file:///d:/wed%20dev/OBCrew/lib/domain/entities/booking_models.dart#IncidentType)
* **Modals:** [lib/screens/jobs/widgets/customer_rating_bottom_sheet.dart](file:///d:/wed%20dev/OBCrew/lib/screens/jobs/widgets/customer_rating_bottom_sheet.dart), [lib/screens/jobs/widgets/report_incident_bottom_sheet.dart](file:///d:/wed%20dev/OBCrew/lib/screens/jobs/widgets/report_incident_bottom_sheet.dart), [lib/screens/jobs/widgets/booking_cancel_bottom_sheet.dart](file:///d:/wed%20dev/OBCrew/lib/screens/jobs/widgets/booking_cancel_bottom_sheet.dart)

#### 1. Cancel Booking
- **Endpoint:** `POST /bookings/:id/cancel`
- **Payload:** `{"reason": "Customer unreachable / phone switched off"}`

#### 2. Customer Star Rating & Feedback
- **Endpoint:** `POST /booking-rating/crew`
- **Payload:**
  ```json
  {
    "bookingId": "7dd4057b-...",
    "rating": 5,
    "feedback": "Cooperative customer and easy to locate."
  }
  ```

#### 3. Report Incident / Dispute
- **Endpoint:** `POST /incidents`
- **Payload:**
  ```json
  {
    "bookingId": "7dd4057b-...",
    "incidentType": "SAFETY_CONCERN",
    "description": "Unsafe roadside environment."
  }
  ```
- **Supported Incident Types:**
  - `SAFETY_CONCERN`
  - `PAYMENT_DISPUTE`
  - `CUSTOMER_MISBEHAVIOR`
  - `PROPERTY_DAMAGE`
  - `FRAUD_ATTEMPT`
  - `OTHER`

---

### Module 6: Mechanic Repair Quotation Suite (Mechanic Partner Only)
* **Domain Models:** [lib/domain/entities/booking_models.dart](file:///d:/wed%20dev/OBCrew/lib/domain/entities/booking_models.dart#QuoteItem)
* **Persistence Service:** [lib/data/services/quote_persistence_service.dart](file:///d:/wed%20dev/OBCrew/lib/data/services/quote_persistence_service.dart)
* **UI Modals:** [lib/screens/jobs/widgets/mechanic_contact_bottom_sheet.dart](file:///d:/wed%20dev/OBCrew/lib/screens/jobs/widgets/mechanic_contact_bottom_sheet.dart), [lib/screens/jobs/widgets/mechanic_quote_bottom_sheet.dart](file:///d:/wed%20dev/OBCrew/lib/screens/jobs/widgets/mechanic_quote_bottom_sheet.dart)

#### 1. Customer Intake Contact Details
- **Endpoint:** `GET /mechanic/intake/contact/:bookingId`
- **State Guard:** Strictly enforced by backend: allowed ONLY when status is `ACCEPTED`, `ARRIVED`, or `IN_PROGRESS`.
- **Response (200 OK):**
  ```json
  {
    "success": true,
    "data": {
      "bookingCode": "OB-969824",
      "status": "IN_PROGRESS",
      "customer": {
        "name": "User",
        "phone": "+15550000001"
      },
      "mechanic": {
        "name": "Partner",
        "phone": "+916666622222"
      }
    }
  }
  ```
- **Instant UI Pattern:** `showMechanicContactBottomSheet` launches immediately in 0ms using initial data from `booking.customer` while running intake verification asynchronously in the background.

#### 2. Submit Repair Quote (Parts & Labor Breakdown)
- **Endpoint:** `POST /mechanic/quote/:bookingId/submit`
- **State Guard:** Allowed ONLY when booking status is `IN_PROGRESS`.
- **Payload Schema:**
  ```json
  {
    "items": [
      {
        "title": "Brake Pad Front",
        "isSparePart": true,
        "quantity": 2,
        "unitPrice": 600
      },
      {
        "title": "General Service Labor",
        "isSparePart": false,
        "quantity": 1,
        "unitPrice": 500
      }
    ],
    "notes": "OEM replacement parts with 6-month warranty",
    "partsCost": 1200,
    "laborCost": 500
  }
  ```
- **Response (201 Created):**
  ```json
  {
    "success": true,
    "quoteId": "822352b3-7530-41a5-86c3-49e1baef7346",
    "totalPartsCost": 1200,
    "totalLaborCost": 500,
    "totalQuoteAmount": 1700,
    "status": "PENDING_APPROVAL",
    "itemCount": 2,
    "otpExpiresAt": "2026-11-27T06:16:34.929Z"
  }
  ```

#### 3. Quote Persistence & Duplicate Submission Prevention
- **The Problem Solved:** The backend does not embed quote relations inside `GET /bookings/my`. Background polling wiped out `activeQuote`, causing the button to revert from "QUOTE SUBMITTED" back to "SUBMIT REPAIR ESTIMATE" and letting mechanics try duplicate submissions.
- **The Solution:**
  1. `QuotePersistenceService` writes every successful quote result to `SharedPreferences` (`obcrew_quote_<bookingId>`) and in-memory cache.
  2. `MyBookingsNotifier` and `ActiveBookingNotifier` auto-hydrate quotes whenever bookings load.
  3. `canQuote` is permanently set to `false`, the button is permanently hidden, and the card locks as **"QUOTE SUBMITTED (Awaiting Approval)"**.

---

### Module 7 (Phase 4): Real-Time Socket.IO Dispatch, Road Routing & Utilities
* **Socket Services:** [lib/data/services/crew_socket_service.dart](file:///d:/wed%20dev/OBCrew/lib/data/services/crew_socket_service.dart), [lib/providers/socket_provider.dart](file:///d:/wed%20dev/OBCrew/lib/providers/socket_provider.dart)
* **Routing & Location:** [lib/data/services/routing_service.dart](file:///d:/wed%20dev/OBCrew/lib/data/services/routing_service.dart), [lib/data/repositories/geolocator_location_repository.dart](file:///d:/wed%20dev/OBCrew/lib/data/repositories/geolocator_location_repository.dart), [lib/core/utils/location_permission_helper.dart](file:///d:/wed%20dev/OBCrew/lib/core/utils/location_permission_helper.dart)

1. **Part 4A — Live GPS Telemetry (`obpark-maps`) & Road Polylines:**
   * `CrewNotificationSocketService` connects to `ob-park-backend` (`/`, `query: { userId }`, JWT auth) and listens for `notification:alert` (`NEW_JOB_OFFER`).
   * `CrewLocationSocketService` connects to `obpark-maps` (`/location`, JWT auth) and emits `crew:location_ping` (every 6s / 5m, with `crewId` aligned to JWT `sub` and `jobId` when active) and `crew:go_offline` cleanly on Offline/Logout.
   * `RoutingService.fetchDirections()` calls `GET /routing/directions` on `obpark-maps`, swapping GeoJSON `[lng, lat]` to `LatLng(lat, lng)` for `JobInteractiveMapWidget` road polylines and ETA metrics.
2. **Part 4B — Mechanic Breakdown Dispatch:**
   * `ActiveBookingNotifier.accept()` and `arrive()` route `BookingServiceType.mechanic` requests to `POST /mechanic/dispatch/:id/accept` (optional `estimatedArrivalMinutes`) and `POST /mechanic/dispatch/:id/arrive`, while `DRIVER` trips continue using `/bookings/:id/accept` and `/bookings/:id/arrive`.
3. **Part 4C — Profile Photo, Base Profile, Batch KYC & Incident Lookup:**
   * `HttpAuthRepository` & `HttpProfileRepository` wire `GET /profile`, `GET /profile/photo`, `PATCH /profile/photo` (multipart `photo`), and `DELETE /profile/photo`, with real error propagation and `SharedPreferences` sync on `updateProfile()`.
   * `HttpKycRepository.uploadMultipleDocuments()` implements `POST /crew/documents/upload-multiple` (up to 6 documents, with sequential fallback).
   * `HttpBookingRepository.getIncidentById()` implements `GET /incidents/:id` (parsing `adminNotes` and `resolvedAt`).

---

## 4. Resilience, Caching & Performance Architecture

### 1. 0ms Synchronous Modal Launch Pattern
To eliminate the 2–4 second delay when tapping action buttons:
- Modal sheets are never placed behind `await networkCall()`.
- `showModalBottomSheet()` is invoked **synchronously in 0ms**.
- Fallback initial data from the active booking model is rendered immediately.
- Network verification runs inside the modal's `initState` with subtle micro-spinners.

### 2. Button-Level Tactile Feedback vs Screen Flashing
- In `MechanicJobsScreen`, screen-replacing full-body spinners (`Center(child: CircularProgressIndicator())`) are restricted to cold start when no booking is loaded.
- Action triggers (Arrive, OTP, Complete, Cancel) use inline button loading indicators and disable double-tapping, preserving scroll position and visual continuity.

### 3. Single-Flight Token Refresh, Session Restoration & Active-Job Persistence
- **Single-Flight Auth Lock:** `HttpAuthRepository.refreshToken()` and `AuthNotifier.restoreSession()` deduplicate concurrent calls via `_refreshInFlight` / `_restoreInFlight` so simultaneous `401` retries or startup checks never race on rotating refresh tokens, and transient timeouts never trigger false logouts.
- **Direct Token Header Injection:** On `401 Unauthorized`, repositories inject `'Authorization': 'Bearer ${newTokens.accessToken}'` directly into the retry request.
- **Active Job Persistence Across Google Maps:** `ActiveBookingNotifier` persists `accepted`, `arrived`, and `inProgress` bookings to `SharedPreferences` (`obcrew_active_booking_<userId>`), verifies status via `GET /bookings/:id` instead of blindly dismissing on `/bookings/my` polls, and `MainShellScreen` auto-switches to the **Jobs** tab if an active trip is restored on restart.

---

## 5. Comprehensive Directory & File Structure Map

```
lib/
├── main.dart
├── core/
│   ├── theme/app_colors.dart                  # Brand colors & typography tokens
│   ├── utils/
│   │   ├── location_permission_helper.dart    # GPS & location permission enforcement
│   │   ├── map_navigation_helper.dart         # External Google Maps turn-by-turn launcher
│   │   └── map_style_constants.dart           # Custom Google Map JSON style
│   └── widgets/
│       ├── obcrew_bottom_nav.dart             # Driver / Mechanic bottom navigation
│       ├── onboarding_kyc_header.dart         # Shared KYC header & watermark
│       ├── partner_icons.dart                 # Custom vector partner icons
│       └── user_avatar.dart                   # Reusable partner avatar widget
├── data/
│   ├── repositories/
│   │   ├── geolocator_location_repository.dart # Native GPS stream & immediate fix
│   │   ├── http_auth_repository.dart          # Login, JWT/refresh lock, /profile, /profile/photo
│   │   ├── http_booking_repository.dart       # Driver & Mechanic lifecycle, quotes, ratings, incidents
│   │   ├── http_duty_repository.dart          # Duty status toggle & REST location fallback
│   │   ├── http_earnings_repository.dart      # Wallet balances, history, 60fps in-memory cache
│   │   ├── http_kyc_repository.dart           # Single & batch (/upload-multiple) KYC uploads, bank details
│   │   ├── http_notification_repository.dart  # Inbox notifications & read-all receipts
│   │   ├── http_profile_repository.dart       # Crew profile, avatar upload/delete, cache sync
│   │   └── mock_*.dart                        # Mock repositories for isolated testing/dev
│   └── services/
│       ├── crew_socket_service.dart           # Socket.IO / (NEW_JOB_OFFER) & /location (pings, go_offline)
│       ├── quote_persistence_service.dart     # Persistent SharedPreferences cache for quotes
│       └── routing_service.dart               # obpark-maps GET /routing/directions GeoJSON parser
├── domain/
│   ├── entities/
│   │   ├── auth/auth_models.dart              # Login, Tokens, AuthUser entities
│   │   ├── billing/                           # Invoice, BilledItem, CatalogItem, PaymentMethod
│   │   ├── help/                              # HelpFaqItem, HelpTopic
│   │   ├── mechanic/                          # InventoryRequestItem, MechanicServiceItem, ServiceHistory
│   │   ├── referral/referral_data.dart
│   │   ├── agency_invite.dart, bank_details.dart, booking_models.dart, dashboard_data.dart
│   │   ├── earnings_models.dart, incentive_models.dart, kyc_document.dart, location_models.dart
│   │   ├── mechanic_dashboard_data.dart, notification_models.dart, partner_type.dart
│   │   └── profile_models.dart, service_area_models.dart, trip_models.dart
│   ├── repositories/                          # Abstract contracts (auth, booking, duty, earnings, kyc,
│   │                                          # location, notification, profile, billing, trips, etc.)
│   └── services/image_picker_service.dart
├── providers/
│   ├── auth_provider.dart                     # AuthNotifier (single-flight restoreSession)
│   ├── billing_provider.dart, dashboard_provider.dart, duty_provider.dart, earnings_provider.dart
│   ├── booking_provider.dart                  # ActiveBookingNotifier (persisted) & MyBookingsNotifier
│   ├── help_center_provider.dart, incentive_provider.dart, kyc_provider.dart, location_provider.dart
│   ├── mechanic_dashboard_provider.dart, mechanic_services_provider.dart, notification_provider.dart
│   ├── partner_selection_provider.dart, profile_provider.dart, referral_provider.dart
│   ├── service_area_provider.dart, trips_provider.dart
│   └── socket_provider.dart                   # CrewSocketCoordinator (job offers + GPS pings + go_offline)
└── screens/
    ├── app_onboarding/                        # AppOnboardingScreen
    ├── auth/                                  # LoginScreen & WhatsAppOtpBottomSheet
    ├── earnings/                              # EarningsTabScreen & InteractiveEarningsChart
    ├── help/                                  # HelpCenterScreen & support modals
    ├── home/                                  # MainShellScreen, HomeScreen & AgencyInvitesBottomSheet
    ├── incentives/                            # IncentivesScreen & tabs
    ├── jobs/                                  # JobsScreen & widgets:
    │   └── widgets/
    │       ├── booking_cancel_bottom_sheet.dart, booking_otp_dialog.dart
    │       ├── custom_map_markers.dart, customer_rating_bottom_sheet.dart
    │       ├── job_interactive_map_widget.dart, job_vector_map_canvas.dart
    │       ├── map_controls_overlay.dart, map_permission_fallback_card.dart
    │       ├── mechanic_contact_bottom_sheet.dart, mechanic_quote_bottom_sheet.dart
    │       └── report_incident_bottom_sheet.dart
    ├── mechanic/                              # billing/, common/, history/, home/, inventory/, jobs/,
    │                                          # messages/, services/
    ├── my_trips/                              # MyTripsScreen & TripCompletedScreen
    ├── notifications/                         # NotificationsScreen & NotificationItemCard
    ├── onboarding_kyc/                        # ChoosePartnerType, PartnerProfileDetails,
    │                                          # VerificationInProgress, VerifyDocuments & BankDetailsSheet
    ├── profile/                               # ProfileTabScreen
    ├── referral/                              # ReferAndEarnScreen
    ├── service_area/                          # ServiceAreaScreen & coverage widgets
    └── splash_screen/                         # SplashScreen startup session restoration
```

---

## 6. Guide: How to Integrate Any Future Endpoint

To connect any future backend endpoint, follow this strict 3-step pattern:

### Step 1: Define Models in `lib/domain/entities/`
Create immutable Dart classes with `fromJson` and `toJson`:
```dart
class NewFeatureModel {
  final String id;
  final String title;

  const NewFeatureModel({required this.id, required this.title});

  factory NewFeatureModel.fromJson(Map<String, dynamic> json) =>
      NewFeatureModel(id: json['id'] as String, title: json['title'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'title': title};
}
```

### Step 2: Implement Repository Method in `lib/data/repositories/`
Use `_get()` or `_post()` which automatically handles 401 token refresh:
```dart
Future<NewFeatureModel> fetchFeature(String id) async {
  final response = await _get(Uri.parse('$_baseUrl/feature/$id'));
  if (response.statusCode == 200) {
    return NewFeatureModel.fromJson(jsonDecode(response.body));
  }
  throw BookingException('Failed to fetch feature (${response.statusCode})');
}
```

### Step 3: Wire into Riverpod Notifier in `lib/providers/`
Expose the state to the UI via a Riverpod `Notifier`:
```dart
class FeatureNotifier extends Notifier<FeatureState> {
  @override
  FeatureState build() => const FeatureState();

  Future<void> load(String id) async {
    final repo = ref.read(featureRepositoryProvider);
    final data = await repo.fetchFeature(id);
    state = state.copyWith(feature: data);
  }
}
```
All UI widgets simply consume `ref.watch(featureNotifierProvider)`. **Zero lines of presentation code require manual network logic.**
