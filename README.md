# Coozy The Cafe ☕

<p align="center">
  <img src="assets/images/app_logo_clear_bg.png" alt="Coozy The Cafe Logo" width="140"/>
</p>

<p align="center">
  <strong>An enterprise-grade, offline-first Cafe Management System & Point of Sale (POS) application built with Flutter, Clean Architecture, and AI-native engineering.</strong>
</p>

<p align="center">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.50.4-02569B?logo=flutter&style=for-the-badge" alt="Flutter"></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.14.4-0175C2?logo=dart&style=for-the-badge" alt="Dart"></a>
  <a href="https://drift.simonbinder.eu/"><img src="https://img.shields.io/badge/Storage-Drift%20%7C%20SQLite%20%7C%20WASM-blue?style=for-the-badge" alt="Drift SQLite"></a>
  <a href="https://bloclibrary.dev"><img src="https://img.shields.io/badge/State-BLoC%20%26%20Cubit-blueviolet?style=for-the-badge" alt="BLoC"></a>
  <a href="https://github.com/yazaddumasia/coozy_the_cafe/blob/main/LICENSE"><img src="https://img.shields.io/badge/License-Unlicense-green.svg?style=for-the-badge" alt="License"></a>
  <a href="https://yazaddumasia.github.io/coozy_the_cafe/"><img src="https://img.shields.io/badge/Demo-Live%20Web-8A2BE2?style=for-the-badge&logo=googlechrome&logoColor=white" alt="Live Demo"></a>
</p>

<p align="center">
  <a href="#live-demo">Live Demo</a> •
  <a href="#highlights">Highlights</a> •
  <a href="#architecture-diagram">Architecture Diagram</a> •
  <a href="#modular-package-structure">Modular Architecture</a> •
  <a href="#enterprise-architecture--technical-standards">Technical Standards</a> •
  <a href="#ai-powered-development">AI-Native Engineering</a> •
  <a href="#getting-started">Getting Started</a> •
  <a href="#quality-assurance--verification">QA & Testing</a>
</p>

---

## 🚀 Overview & Executive Summary

**Coozy The Cafe** is a feature-rich cafe management and hospitality operations application designed for managing dining floors, taking tableside orders, running kitchen queues, controlling inventory & waste, and supporting multi-device staff workflows — built on a modular Flutter Clean Architecture.

Bridging front-of-house hospitality with back-of-house supply chain logistics, Coozy delivers an end-to-end POS, walk-in waitlist, daily sold-out board, Kitchen Display System (KDS), split-bill & multi-tender checkout, void/refund audit trail, inventory & waste intelligence, dynamic loyalty rewards, peer-to-peer (P2P) LAN synchronization, an offline-first outbox sync engine with Conflict Center (`synchronise`), and a native on-device local AI operations assistant (`ai_assistant`).

Engineered with **Strict Modular Clean Architecture (31 feature packages + 3 core packages)**, **Drift ORM (46 tables & 20 DAOs across native SQLite & WebAssembly)**, and **BLoC/Cubit State Management**, this codebase serves as a comprehensive reference for cross-platform Flutter engineering, zero-cloud-lock-in operations, and AI-augmented developer workflows.

---

## 🌐 Live Demo

Explore the app online here (compiled to WebAssembly / CanvasKit via [GitHub Actions](.github/workflows/deploy.yml)):

👉 **[Launch Coozy The Cafe Live Web Demo](https://yazaddumasia.github.io/coozy_the_cafe/)**

---

## 🌟 Highlights

### 🍽️ Dining, Orders & Kitchen Operations
- **Waiter Order Placement & POS**: Fast, touch-friendly order-taking workflow with menu searching, category/subcategory filtering, combo meal bundle pickers, item variations, parcel flags, custom remarks, and table binding.
- **Table Management & Dining Layout**: Real-time table status tracking (`empty`, `occupied`, `pendingBill`, `reserved`) unified across active kitchen orders and seated walk-in waitlist parties (`TablePickerDao`), drag-and-drop floor reordering, interactive table layout grid, and individual **table QR code generation & scanning**.
- **Walk-In Waitlist & Quick Seating** (`walk_in_waitlist`): Full 6-state guest queue lifecycle (*Waiting*, *Table Ready / Notified*, *Seated*, *Completed*, *Cancelled*, *No-Show*) with queue position badges, 20-minute long-wait urgency indicators, a live Home bottom-navigation badge (`HomeScreenBottomNavBar`), party-size table sorting with undersized-table confirmation, optional **Open Menu on Seat** toggle (`navigateToMenuOnWaitlistSeat`), seated actions (*Open Menu*, *Free Table*, *Change Table*, *Re-queue*, *Call Guest*), and automatic waitlist completion when the table's order is settled (`OrdersDao.markOrderCompleted`).
- **Daily Sold-Out Board** (`sold_out_board`): Real-time 86'd / sold-out toggling for menu items and individual variations, category sold-out badges, status filtering, and a one-tap daily availability reset.
- **Kitchen Display System (KDS)**: Dedicated live kitchen order queue for kitchen staff to progress ticket items (*Pending* → *Preparing* → *Ready* → *Served* / *Cancelled*) in real time.
- **Table Reservation System**: Complete reservation lifecycle tracking (*Pending*, *Confirmed*, *Seated*, *Completed*, *Cancelled*) with guest details, party size, date/time slots, and table assignment.

### 💰 Billing, Checkout & Customer Loyalty
- **Split Bill, Tipping & Multi-Tender Checkout** (`checkout`): Supports single and multi-tender payments (Cash, Card, UPI/Digital), equal or by-items guest bill splitting, configurable tipping (`tip_selector_card`), multi-tier taxes, discounts, extra fees, decimal round-off, and Settings toggles (`enableCheckoutTip`, `enableMultiTenderPayment`, `enableSplitBill`).
- **Customer Loyalty Program**: Configurable loyalty tiers (*Bronze*, *Silver*, *Gold*, *Platinum*), automatic points accrual on orders, and seamless point redemption as bill discounts.
- **Invoicing & Digital Receipts**: Full invoice history with printable PDF receipts, customizable business headers, tax breakdowns, on-screen PDF preview, and cross-platform sharing.
- **Combo & Bundle Deal Engine** (`combo_engine`): Interactive multi-step combo creator wizard (`combo_form_dialog`), bundle deal pricing rules, drag-and-drop/manual combo reordering (`combo_reorder_page`), and dynamic bundle item picker dialogs integrated into the POS ordering workflow.
- **Void & Refund Audit Log** (`void_refund_log`): Immutable audit trail for item voids, order cancellations, invoice voids, refunds, and post-settlement invoice edits with preset reason dialogs (`VoidReasonDialog`) and date-range/event filters.

### 📦 Inventory, Recipes & Supply Chain
- **Ingredient & Stock Tracking**: Granular inventory control with units of measurement (UOM), cost tracking, and stock adjustment history.
- **Food Waste Logging & Shelf Counts** (`waste_and_shelf`): Categorized ingredient waste tracking (*Spoiled*, *Expired*, *Dropped / Spilled*, *Overcooked / Burned*, *Quality Reject*) and atomic end-of-day batch physical shelf counts with discrepancy/overage/shortage summaries.
- **Recipe Management**: Link menu items to raw ingredient recipes (BOM) for COGS calculation and automatic inventory depletion, backed by a bundled `recipes_dataset.json`.
- **Inventory Intelligence & Auto-Reorder**: Smart stock monitoring with configurable min-max thresholds, instant alert cards, and automated reorder quantity suggestions (`inventory_intelligence`).
- **Supplier Purchases & Expense Tracking**: Vendor log management, incoming purchase receipts, and operational cafe expenditure logging.

### 👥 Staff, Business Profile & Multi-Device Sync
- **Staff & Shift Management**: Employee directory, attendance logs, leave request tracking, role-based permissions, and 5-chart **Staff Analytics** (`StaffReportSubScreen`: Attendance Trend with `0.5`-weighted Half-Days & merged Leave records, Working Hours vs Target, Leave Distribution, Employee Performance, and Payroll & Headcount by Role).
- **Business Profile & Dual Currency**: Dedicated configuration for cafe branding, legal registration/tax IDs, contact information, social links, locale-aware default currency detection (`WorldCountry`) with non-blocking background IP geolocation (`IpLocationRepositoryImpl` 5-min TTL cache), primary/secondary currency formatting (`CurrencyFormatter`), and exchange rate caching.
- **Local Wi-Fi P2P Multi-Device Sync**: Decentralized peer-to-peer LAN sync (`LocalP2pSyncService`) between a primary POS Hub and client waitstaff/kitchen terminals with constant-time pairing token WebSocket authentication (`x-coozy-sync-token`), private LAN/loopback host & port validation, UDP beacon sender-IP verification, and strict payload/client/outbox bounds (`256 KB` payload, `64` clients, `500` outbox entries) — completely offline without cloud lock-in.
- **User Activity Audit Timeline & RBAC History Inspector** (`activity_tracking` & `rbac_management`): Dedicated `UserActivityLogsTable` (9 composite & lookup indexes) & `UserActivityLogsDao` tracking mutating operations (`create`, `update`/`edit`, `delete`, `void_refund`, `rbac`, `auth`) across the app with dual actor/target provenance, automatic `[REDACTED]` credential/secret diff scrubbing, multi-user PBKDF2 authentication, and strict authority-tier visibility (Tier 1 `owner`/`superuser`/`admin` sees all tiers; Tier 2 `manager` & custom roles see strictly below-owner tier; Tier 3 blocked; log single-delete & range-purge strictly locked to `owner`/`superuser` behind confirmation dialogs). Built with `shared.ResponsiveLayout` across Mobile Portrait, Phone Landscape, Tablet, and Desktop/Web, 12-hour AM/PM timestamps (`DateUtil`), per-person Permissions-first + History-on-top views (both standalone `/activity-timeline` and embedded inside `RbacManagementPage`), JSON backup export/import, and 20-item chunked backend push & paginated delta/tombstone sync.
- **Offline-First Edge Sync Engine & Conflict Center** (`synchronise`): Persistent mutation outbox queue (`SyncQueueTable` & `SyncDispatcher`), automatic/manual queue flush and full sync across **32 synced entity types** supporting `CREATE`, `UPDATE`, `DELETE`, `REORDER`, `VOID`, and `REFUND` operations, chunked batch sync for `orders`, `invoices`, and `user_activity_logs` (`/api/v1/sync/*/batch`, chunks of 20), paginated delta cursor & tombstone pull (`GET /api/v1/sync/pull?cursor=...&entity_types=...` with tier-isolated client cursors), per-mutation `mutationIds` chunk acknowledgments, transactional offline invoice/order enqueueing (`InvoicesDao.createInvoice`, `WaiterOrderPlacementLocalDataSourceImpl`), HTTPS-enforced `SyncRemoteDataSourceImpl` (20s timeout, `X-Transaction-ID`, sanitized errors), configurable sync interval, live Sync Indicator, and **Sync Conflict Center** (`SyncConflictCenterWidget` inside `SyncDashboardPage`, classifying failures as `transient`, `validation`, `conflict`, `unsupported`, or `unknown` with retry for transient errors and discard protection blocking removal of financial `invoices` mutations).
- **Hardware & Thermal Printing**: ESC/POS customer receipt and KOT printing support via Bluetooth, USB, and network thermal printers (`esc_pos_utils_plus`, `print_bluetooth_thermal`, `flutter_thermal_printer`), plus barcode generation.

### 📊 Analytics, Reliability & Developer Experience
- **21 BI Report Dimensions & Interactive Deep Drill-Downs** (`reports`): Syncfusion charts, dual top-item quantity/revenue rankings (`TopSellingItemsAnalytics`), concurrent companion trend/payment/expenditure loading (`SalesDashboardView`, `ProfitLossView`), BCG Menu Engineering Matrix (*Stars, Plowhorses, Puzzles, Dogs*), Business Pulse overview KPIs, P&L, Peak Hours, Customer & Loyalty Insights, Table Performance, Staff Attendance, and Inventory/Purchases/Expenditure/Stock Adjustments — built with shared `AnalyticsPageShell`, `AnalyticsKpiStrip`, `AnalyticsChartCard`, `ResponsiveChartGrid`, interactive multi-level drill-down modals (`ReportDrillDownCubit` across 9 SQLite ledger queries), multi-section `ReportDataTable` switchers, **Excel (XLSX), UTF-8 BOM CSV (`compute` isolate), and multi-section PDF exports** (`ReportExportDataMapper`), debounced search, memoized charts, and 25-row / 20-row paginated tables.
- **Upgraded AI Demand & Operations Insights** (`InsightsDashboardView` + `OfflineForecastingEngine` + 7 modular `insights/` cards): Deseasonalized Holt-Winters 7-day revenue & order forecasting with damped weekday seasonality and 80% confidence intervals, weekday demand patterns, top-15 dish-level prep forecasts (`DishDemandForecast`), 7-day reservation prep windows (`ReservationPrepWindow` morning/afternoon/evening slots), waste-aware inventory burn-rate & prioritized `Smart Reorder Plan` (`ReorderUrgency`: `critical`, `soon`, `watch` with preferred supplier/cost estimation), co-ordered basket-affinity `Combo Opportunities` (`ComboOpportunity`), prioritized `InsightsBriefSignal` executive brief with preview/copy & one-tap **"Ask AI Assistant"** deep-link handoff, and an interactive **What-If Simulator** (`demandShiftPct` `-30%..+50%`, `bufferDays` `1..14`).
- **Menu Catalog, Prep Durations & Variations** (`menu_item`): Supports flexible dietary tags (Vegetarian, Vegan, Non-Vegetarian, Seafood, Gluten-Free, etc.), split cooking duration formatting (`duration` minutes + `durationSeconds` `0..59`), optional nullable dish descriptions & simple-item default variations (unnamed variation fallback + string-capable `quantity` with measuring unit normalization), and Drift v3 automatic duration/flag repair on upgrade.
- **On-Device Local AI Operations Assistant** (`ai_assistant`): Strictly offline AI chatbot across active native platforms (**Android, iOS, Linux**; Web excluded via `kIsWeb` and unused desktop targets removed, with hardware-accurate GPU flags in `_IoDeviceCapabilityDataSource`), powered by `flutter_edge_ai` (`^2.9.6`), `flutter_edge_ai_litertlm` (`^1.25.2`), and `memory_info` (`^0.1.0`), gated to `Owner`, `Manager`, `Admin`, and `SuperUser` accounts via `AiAccessPolicy` and `AppRouter.evaluateRedirect`. Features **9 RAM tiers** (2 GB to 32 GB) with a 512 MB free-RAM headroom budget and Android/iOS memory-pressure unloading, **10 curated ungated `.litertlm` model presets** plus local `.litertlm` import, **background downloads with OS progress/result notifications & inline Cancel** (`AiAssistantRepositoryImpl`, `LocalAiModelDownloadNotifier`, `NotificationApi` Android `dataSync` foreground service + `ActionBroadcastReceiver` / `IsolateNameServer` port, notification-tap deep-linking to `/ai-assistant`), **8 read-only Drift & report tools** (`AiCafeToolRegistry`), modular Studio UX (`AiContextStrip`, dismissible `AiDisclaimerBanner`, 2-tab `AiModelManagerModal` split into dedicated hardware/download/catalog/installed/dialog widgets, stadium-capsule composer), `initialPrompt` / `?prompt=` route deep-linking (`startNewSession: true`), a mandatory versioned **Terms & Accuracy Policy Consent Gate** (`v1.0`, HTML rendered with third-party model license notices and reset on logout), 1,000-character prompt limit, untrusted-data prompt guardrails, control-character sanitization, and waitlist guest-name masking. Chat sessions & messages persist solely in local-only Drift tables (`ai_chat_sessions`, `ai_chat_messages`) and are never synced to the cloud.
- **Data Safety, Security Hardening & High-Speed Seeders**: Built-in full database JSON export with strict bounds validation on import and native-default sensitive staff PII redaction (`DatabaseJsonExportService`), **authenticated AES-256-GCM** encrypted database backups supporting both device-bound **`CZBK2`** keys (`FlutterSecureStorage`) and portable passphrase-protected **`CZBK3`** envelopes (16-byte random salt + PBKDF2-HMAC-SHA256 100,000 iterations, AAD `coozy_backup_v3_pbkdf2` via `DatabaseBackupCrypto`) with SQLite 3 magic-header checks, salted PBKDF2-HMAC-SHA256 credential hashing (`SecurityStorageService` via WebCrypto `SubtleCrypto` / isolate helpers), expiring single-use OTP & password-reset challenges (`OtpChallengeVerifier`), protected `GoRouter` auth redirects (`AppRouter.evaluateRedirect`), strict Web CSP incl. `form-action 'self'` (`web/index.html`), CSV formula-injection neutralization (`ReportExportService.sanitizeCsvValue`), PDF preview directory containment (`PathSecurityHelper`), URL/ESC-POS/LAN-or-`.local` printer target sanitization (`ThermalPrinterService`), and transactional chunk-batched demo seeders (`FakeDataHelper`, `FakeReportDataSeeder`, `FakeFeatureDataSeeder`) populating 20 operational datasets (~9,700+ multi-horizon orders, direct POS & split-bill invoices, 35-day rolling staff shifts, waste/shelf logs, waitlist, and void logs).
- **Adaptive UI, Empty Views & Lifecycle Polish**: Dynamic particle animations, soft neumorphic elements, responsive layouts (mobile, tablet, desktop, web/WASM), light/dark/high-contrast theme switching, filter-preserving BLoC pagination (`OrderManagementBloc`, `InventoryPickerBloc`, `MenuSubcategoryBloc`), dedicated standalone empty views (`OrderListEmptyView`, `CategorySelectionEmptyView`, `InventoryPickerEmptyView`, `StaffReportEmptyView`, `ModelManagerInstalledEmptyView`), shared `BottomPadding` & `StringUsableExt` (`.isUsable`), and `.clear()`-before-`.dispose()` controller hygiene.
- **Multi-Language Localization**: JSON-backed UI translation (`assets/locale/locale_en.json`, `LocaleKeys`, `TrackConstants`, and `LocaleCubit`).
- **Companion Backend Specification**: Ships with [`BACKEND_API_SPECIFICATION.md`](BACKEND_API_SPECIFICATION.md) (`v2.7.0-PROD`), aligned with the companion Rust backend (`coozy_backend` `v016`, OpenAPI 3.1.0 & Postman v2.1 collection) as well as the Go / PostgreSQL / Redis / WebSocket contract — covering 33/30-scope RBAC (`chef` + `sold_out:write`, `waiter` + `reservations:write`, owner/superuser-locked `activity:delete`), tier-scoped `user_activity_logs` & chunked `/activity-logs` sync, Drift v3 menu durations/variations, all 21 BI reports + 9 drill-downs, 6-state waitlist/table integration, all 32 synced entity types + `VOID`/`REFUND` mutations, `CZBK2`/`CZBK3` backups, and the strictly device-local `ai_assistant` boundary.
- **AI-Assisted Development**: Workspace rules (`.agents/AGENTS.md`, `.agents/rules/security-rules.md`), project & security skills (`.agents/skills/` & `.config/dart_skills/skills_config.json`), and Marionette `1.1.0` MCP integration (`marionette_flutter`) for live UI inspection, hot reloads, and agentic pair programming.

---

## 📸 Screenshots

Coming soon.

---

## 🗺️ Architecture Diagram

High-level module and workflow overview across Cafe Setup & Operations, Ordering & Fulfillment, Platform Support, and Checkout & Records (generated via [GitDiagram](https://gitdiagram.com/YazadDumasia/coozy_the_cafe)):

<p align="center">
  <img src="docs/images/architecture-diagram.png" alt="Coozy The Cafe Architecture Diagram" width="900"/>
</p>

---

## 📦 Modular Package Structure

The project strictly follows **Modular Clean Architecture**. Every business capability is an isolated package under `lib/packages/`, cleanly separated into infrastructure, operational domains, and platform services:

### 1. Root & Core Foundation (3 Core Packages)
```
lib/
├── main.dart                    # App initialization, Marionette debug binding, theme & router binding
├── injection.dart               # Central Service Locator (GetIt) coordinator
└── packages/
    ├── core/                    # Shared utilities, failure types, DateUtil, CurrencyFormatter, GoRouter, DI (sl)
    ├── database/                # Drift ORM (46 tables, 20 DAOs), web WASM sync, backup, JSON export & seeders
    └── shared/                  # Design tokens, MaterialTheme, AppThemeExtension, i18n, analytics shells & shared widgets
```

### 2. Complete Inventory of Feature Packages (31 Feature Modules)

```
lib/packages/
│
├── 🍽️ Dining, Menu & Kitchen Operations (10)
│   ├── waiter_order_placement/  # High-velocity POS & table-side ordering workflow
│   ├── table_management/        # Dining layout grid, table occupancy & QR generator/scanner
│   ├── walk_in_waitlist/        # Walk-in guest waiting queue, preferences & quick table seating
│   ├── kitchen_management/      # Kitchen Display System (KDS) & real-time item ticket queue
│   ├── reservation/             # Reservation lifecycle, party sizing & time slots
│   ├── order_management/        # Order history, KOT appending, reorder & status lifecycle
│   ├── menu_category/           # Menu category taxonomy & display ordering
│   ├── menu_subcategory/        # Subcategory organization & category relationships
│   ├── menu_item/               # Menu catalog, variations, dietary tags & price tiers
│   └── sold_out_board/          # Daily 86'd / sold-out toggle board for items & variations
│
├── 💳 Billing, Invoicing & Loyalty (4)
│   ├── checkout/                # Split bill (equal/by-items), tips, taxes, discounts & multi-tender payment
│   ├── invoice_management/      # Fiscal invoice history, PDF preview & receipt printing
│   ├── customer/                # Customer directory, purchase histories & loyalty tiers
│   └── combo_engine/            # Multi-step combo creator, bundle pricing, reorder & item pickers
│
├── 📦 Inventory, Supply Chain & Finance (6)
│   ├── inventory/               # Ingredient master data, UOM & stock ledger tracking
│   ├── inventory_intelligence/  # Low stock alerts, min-max thresholds & auto-reorders
│   ├── waste_and_shelf/         # Categorized waste logging & end-of-day batch shelf counts
│   ├── recipes/                 # Bill of Materials (BOM), COGS & inventory depletion
│   ├── purchase/                # Vendor management, purchase orders & receiving logs
│   └── expenditure/             # Cafe operating expenses & cash outflow logging
│
├── 👥 Staff, Administration & Sync (7)
│   ├── staff_management/        # Staff directory, attendance, leaves, role tracking & 5-chart payroll/attendance analytics
│   ├── rbac_management/         # Role & direct-permission workspace, multi-user login seeding & embedded User History tab
│   ├── business_profile/        # Cafe branding, legal tax IDs, contact & business onboarding
│   ├── settings/                # App config, checkout toggles, P2P hub setup & thermal printer settings
│   ├── auth/                    # Authentication, OTP/phone login, onboarding & role permissions
│   ├── home_page/               # Central dashboard, KPI cards & drawer/bottom navigation
│   └── synchronise/             # Offline mutation outbox queue, chunked batch push/pull sync, SyncDispatcher & Sync Dashboard
│
├── 📊 Reporting & Audit Intelligence (3)
│   ├── reports/                 # 21 BI reports, 9 drill-downs, seasonal/dish/reorder/combo insights, what-if simulator & XLSX/CSV/PDF export
│   ├── void_refund_log/         # Immutable void, cancellation, refund & invoice-edit audit log
│   └── activity_tracking/       # User activity audit timeline, AM/PM diff viewer, Permissions-first History & chunked backend sync
│
└── 🤖 On-Device Local AI (1)
    └── ai_assistant/            # All-native LiteRT-LM chatbox, 9 RAM tiers, 10 presets, background downloads, 8 DB tools & policy gate
```

### 3. Anatomical Structure of Each Feature Package

Every feature inside `lib/packages/<feature_name>/` adheres strictly to this 3-tier boundary:

```
lib/packages/<feature_name>/
├── data/
│   ├── datasources/             # Local Drift DAOs & remote data source implementations
│   ├── models/                  # Data Transfer Objects (DTOs) with JSON/Drift mapping
│   └── repositories/            # Concrete implementations of domain repository contracts
├── domain/
│   ├── entities/                # Pure Dart business objects (zero UI dependencies)
│   ├── repositories/            # Abstract repository interface contracts
│   └── usecases/                # Single-responsibility business use cases
├── presentation/
│   ├── bloc/                    # Feature BLoC / Cubits (part files + sealed states)
│   ├── pages/                   # Isolated screen folders
│   │   └── <screen_name>/
│   │       ├── <screen_name>.dart         # Screen UI composition
│   │       ├── <screen_name>_actions.dart # Screen action handler mixin
│   │       ├── cubit/                     # Page-specific Cubit (if needed)
│   │       └── widget/                    # Sub-widgets specific to this screen
│   ├── widgets/                 # Common widgets shared across this feature
│   │   └── <widget_name>/
│   │       ├── <widget_name>.dart
│   │       └── widget/          # Sub-components of this widget
│   └── navigation/              # Feature routes and argument schemas
├── <feature_name>.dart          # Feature barrel file exporting public surfaces
└── <feature_name>_injection.dart# Dependency injection registration (GetIt)
```

---

## 🛠️ Enterprise Architecture & Technical Standards

```
┌────────────────────────────────────────────────────────────────────────┐
│                        PRESENTATION LAYER                              │
│         Flutter Pages  │  BLoC / Cubit (Sealed)  │  ValueNotifier      │
└───────────────────────────────────▲────────────────────────────────────┘
                                    │ (Events / States)
┌───────────────────────────────────┴────────────────────────────────────┐
│                          DOMAIN LAYER (Pure Dart)                      │
│        Entities  │  Use Cases (FP Either<Failure, T>)  │  Contracts    │
└───────────────────────────────────▲────────────────────────────────────┘
                                    │ (Repository Pattern)
┌───────────────────────────────────┴────────────────────────────────────┐
│                           DATA LAYER                                   │
│   Drift ORM / SQLite  │  Data Sources  │  SyncDispatcher  │  P2P Sync  │
└────────────────────────────────────────────────────────────────────────┘
```

- **Domain Layer Purity**: The `domain/` layer contains **zero Flutter or UI dependencies**. All asynchronous outcomes are typed with `Either<Failure, T>` using functional programming (`dartz`), preventing unhandled runtime exceptions.
- **State Management (Zero `setState` Rule)**:
  - Strict reliance on `flutter_bloc` (`Bloc` and `Cubit`) backed by `Equatable`.
  - Main events and states are defined with Dart 3 `sealed class` for compile-time exhaustive pattern matching.
  - Sub-events and states are split via `part` / `part of` directives — never imported directly.
  - BLoC `copyWith` supports explicit clearing flags (`bool clearFilter = false`) for nullable filters and types filter states as enums rather than raw strings.
  - Lightweight UI state uses `ValueNotifier` / `ValueListenableBuilder`.
- **Type-Safe Persistence (Drift ORM & SQLite)**:
  - **Drift `schemaVersion => 3` with 46 tables and 20 DAOs** in `CoozyDatabase` (43 operational/syncable tables, `user_activity_logs` audit table, plus 2 local-only AI chat tables: `ai_chat_sessions`, `ai_chat_messages`) with reactive SQL queries, indexed lookups, pagination (`LIMIT` / `OFFSET`), and automatic v1→v2→v3 schema migrations (`durationSeconds` `0..59`, legacy seconds-to-minutes conversion, nullable variation `name`, text variation `quantity`, `isSimpleVariation` flag repair, and `order_items.selectedVariationId` `ON DELETE SET NULL`).
  - Multi-platform support: native SQLite on Android, iOS, and Linux, plus OPFS / Web Workers (`sqlite3.wasm` + `drift_worker.js`) on WebAssembly.
  - Synchronized web database assets via `dart run scripts/sync_drift_web_assets.dart`.
  - Built-in full database JSON export, snapshot restore, and transactional chunk-batched seeders (`FakeDataHelper`, `FakeReportDataSeeder`, `FakeFeatureDataSeeder`) with single-query dataset counts and parameterized cleanup.
- **Theme, Typography & Formatting Tokens**:
  - Full Light, Dark, and High-Contrast mode compliance without hardcoded color literals or fixed font sizes.
  - Powered by Material 3 `Theme.of(context).colorScheme`, `textTheme`, `AppThemeExtension`, and `.withValues(alpha: ...)`.
  - Standardized formatting via `DateUtil`, `CurrencyFormatter.format(...)`, `intl` `NumberFormat`, `FontFeature.tabularFigures()` for counters/timers/totals, and `.inExpandedRow()` for safe title wrapping.
  - Responsive layouts via `shared.ResponsiveLayout` and `shared.showResponsiveModal(...)` for Mobile (`< 550px`), Tablet (`550px - 1200px`), and Desktop/Web (`>= 1200px`), unified analytics primitives (`AnalyticsPageShell`, `AnalyticsKpiStrip`, `AnalyticsChartCard`, `ResponsiveChartGrid`), and `AppWebTitleObserver` for dynamic Web tab titles.
- **Form, Scrolling & Media Polish**:
  - Independent `TextEditingController` and `FocusNode` per input field with `GlobalKey<FormState>`, `AutofillGroup` support, keyboard action chaining, and `.clear()` before `.dispose()` lifecycle hygiene across forms and cubits.
  - Safe scrollable insets (`SafeArea(bottom: false)` + `MediaQuery.viewPaddingOf` / `BottomPadding`), `Scrollbar` + `PrimaryScrollController`, `StringUsableExt` (`.isUsable`), `CachedNetworkImage` (`cached_network_image_ce`) with pre-sized bounds, and dedicated standalone empty-view files (`*_empty_view.dart`).

---

## 🧰 Tech Stack Matrix

| Category | Libraries / Tools |
|---|---|
| **UI Framework** | Flutter `3.50.4`, Dart `3.14.4` (WebAssembly, Android, iOS & Linux), `material_ui` (`^1.14.0`), `cupertino_ui` (`^1.1.8`) |
| **Architecture & DI** | Clean Architecture, `get_it` (`^9.3.0`), `dartz` (`^0.10.1`), `synchronized` (`^3.6.1+3`) |
| **State Management** | `flutter_bloc` (`^9.1.2`), `equatable` (`^3.0.0`), `rxdart` (`^0.28.0`), `ValueNotifier` |
| **Navigation** | `go_router` (`^18.2.0`) with `usePathUrlStrategy()`, `AppRouter.evaluateRedirect`, & `AppWebTitleObserver` |
| **Database & ORM** | `drift` (`^2.36.0`), `drift_flutter` (`^0.3.1`), `sqlite3` (`^3.9.6`) — `schemaVersion => 3`, SQLite3 WASM / OPFS |
| **Localization (i18n)** | `flutter_localization` (`^1.0.0`), `flutter_localizations`, `intl` (`^0.20.3`), `world_countries` (`^4.6.0`) |
| **Charts & Sliders** | `syncfusion_flutter_charts` (`^36.1.30`), `syncfusion_flutter_sliders` (`^36.1.30`) |
| **Animations & Effects** | `animations`, `animated_text_kit`, `lottie`, `flutter_floating_particles`, `flutter_neumorphism_ui` |
| **Media & UI Polish** | `cached_network_image_ce`, `shimmer`, `skeletonizer`, `flutter_slidable`, `flutter_staggered_grid_view` |
| **Hardware, Printing & Scanning** | `printing`, `esc_pos_utils_plus`, `print_bluetooth_thermal`, `flutter_thermal_printer`, `mobile_scanner`, `camera` |
| **Barcodes, Files & QR** | `syncfusion_flutter_barcodes` (`^36.1.30`), `barcode`, `secure_qr_generator`, `file_picker`, `desktop_drop` |
| **PDF & Spreadsheet Export** | `syncfusion_flutter_pdf` (`^36.1.30`), `syncfusion_flutter_pdfviewer` (`^36.1.30`), `syncfusion_flutter_xlsio` (`^36.1.30`), `csv` (`^9.0.0`), `printing` |
| **Notifications & Sync** | `NotificationApi` (`flutter_local_notifications` `^23.2.0` incl. Android `dataSync` foreground download service & Web), `flutter_timezone`, `timezone`, Local P2P (`x-coozy-sync-token`) & `SyncDispatcher` |
| **Geolocation** | `geolocator`, `geocoding` |
| **Networking & Connectivity** | `http`, `internet_connection_checker_plus`, `url_launcher` (validated via `UrlLaunchValidator`) |
| **Security & Storage** | `flutter_secure_storage` (`^11.2.0`), `encrypt` (`AES-256-GCM` `CZBK2`/`CZBK3` backups), `crypto` (`PBKDF2-HMAC-SHA256`), `shared_preferences` |
| **On-Device Local AI** | `flutter_edge_ai` (`^2.9.6`), `flutter_edge_ai_litertlm` (`^1.25.2`), `memory_info` (`^0.1.0`) (Android, iOS, Linux; Web excluded) |
| **Codegen & Linting** | `build_runner` (`^2.17.2`), `drift_dev` (`^2.36.0`), `flutter_gen_runner` (`^5.15.1`), `flutter_lints` (`^6.0.0`) |
| **AI Dev & MCP Tooling** | Google Antigravity IDE, `marionette_flutter` (`^1.1.0`), `marionette_mcp` (`^1.1.0`), `marionette_logging` (`^1.1.0`) |

---

## 🤖 AI-Powered Development

Coozy The Cafe uses **[Google Antigravity IDE](https://antigravity.google)** as its AI coding assistant. The repository ships with workspace-level **agent customizations** inside `.agents/` and Dart/Flutter skill configurations in `.config/dart_skills/skills_config.json` that teach the AI the project's architecture, coding standards, and developer workflows.

### How it Works

```
.agents/
├── AGENTS.md                       # Project rules enforced on every AI interaction
├── rules/
│   └── security-rules.md           # Security & trust-boundary rules enforced across the app
└── skills/
    ├── coozy-the-cafe/
    │   └── SKILL.md                # Deep project-specific skill guide for the AI agent
    ├── flutter-security-engineer/
    │   └── SKILL.md                # Security auditing & OWASP MASVS/ASVS remediation guide
    ├── ponytail/
    │   └── SKILL.md                # Minimalist coding discipline (smallest correct diff)
    └── <dart/flutter/pkg skills>/  # Managed via .config/dart_skills/skills_config.json
```

The agent automatically discovers and follows these files during every session.

---

### Project Rules — `AGENTS.md`

The [`.agents/AGENTS.md`](.agents/AGENTS.md) file defines **strict rules** across 11 engineering areas:

| Rule Area | What It Enforces |
|---|---|
| **Modular Clean Architecture** | Features live in `lib/packages/<feature>/` with `data/`, `domain/`, `presentation/` separation |
| **Domain Purity** | `domain/` must be pure Dart — no Flutter/UI imports; uses `Either<Failure, T>` for error handling |
| **State Management** | No `setState`. Use `flutter_bloc` (Bloc/Cubit) with Equatable; `ValueNotifier` for lightweight UI state |
| **BLoC Structure** | `part` files for events/states, `sealed class` for base classes, explicit clearing flags & enums for filters |
| **Navigation** | All routes via `go_router` defined in `coozy_core.dart`; web route titles registered in `AppRouteName` |
| **Localization & i18n** | JSON locale files in `assets/locale/` grouped by section; mandatory proactive UI string localization; `params:` interpolation |
| **Performance & Formatting** | Paginated Drift queries, lazy list builders, `compute` isolates, `DateUtil`, `CurrencyFormatter.format`, `tabularFigures()` |
| **Shared Screens** | Use `shared.LoadingPage()`, `shared.ErrorPage(...)`, `shared.NoInternetPage(...)` consistently |
| **Form & Input UX** | Explicit `TextEditingController` + `FocusNode` per field, disposed in `dispose()`, `AutofillGroup`, keyboard actions |
| **Theme & Dual-Mode UI** | Dual-theme (Light & Dark) compliance; no hardcoded colors/fonts; `.withValues(alpha: ...)`; `.inExpandedRow()` for titles |
| **Responsive Layout** | `shared.ResponsiveLayout` & `shared.showResponsiveModal` across Mobile (`<550px`), Tablet (`550-1200px`), Desktop/Web (`>=1200px`) |
| **Empty Views & Modularization** | Mandatory standalone empty views (`*_empty_view.dart`) in `widget/` folders; modular sub-widget breakdown |
| **Scrolling, Media & Tap Polish** | `SafeArea(bottom: false)` + `viewPaddingOf`, `PrimaryScrollController`, `CachedNetworkImage`, `HapticFeedback` |
| **Testing & Codegen** | Business-logic unit tests only (upon user confirmation); `dart run build_runner build` & `scripts/sync_drift_web_assets.dart` |

---

### Agent Skills — `.agents/skills/`

- **[`.agents/skills/coozy-the-cafe/SKILL.md`](.agents/skills/coozy-the-cafe/SKILL.md)** provides structured knowledge of the project internals:
  - **Full module map** of the packages under `lib/packages/` (3 core foundation packages + 31 modular feature packages in the repository)
  - **Feature package scaffold** with exact directory and file naming conventions per layer
  - **Dependency injection patterns** using `get_it` with `register<Feature>Dependencies(sl)`
  - **Drift ORM standards** for table definitions, DAO patterns, and web WASM synchronization
  - **Localization lookup** patterns using `context.tr()`, `LocaleKeys`, and `TrackConstants`
  - **Step-by-step guide** for adding a new feature from domain entity through to UI screen
- **[`.agents/skills/flutter-security-engineer/SKILL.md`](.agents/skills/flutter-security-engineer/SKILL.md)** & **[`.agents/rules/security-rules.md`](.agents/rules/security-rules.md)** define security auditing, trust-boundary enforcement, and vulnerability remediation standards across mobile, desktop, and Flutter Web.
- **[`.agents/skills/ponytail/SKILL.md`](.agents/skills/ponytail/SKILL.md)** promotes minimalist, YAGNI-aligned edits that reuse existing utilities and produce the smallest correct diff.
- **Installed Dart & Flutter Skills** (tracked in [`.config/dart_skills/skills_config.json`](.config/dart_skills/skills_config.json)) provide specialized best practices from `package:get_it`, `package:marionette_flutter`, `package:synchronized`, `package:world_countries`, `dart-lang/skills`, and `flutter/agent-plugins`.

---

### MCP Integration (Marionette `1.1.0`)

The project includes **MCP (Model Context Protocol)** support via `marionette_flutter`, `marionette_mcp`, and `marionette_logging` (initialized behind `kDebugMode` in `lib/main.dart`). This enables the Antigravity agent to:

- Take **live screenshots** of the running app
- **Tap, scroll, enter text**, and inspect interactive UI elements during development
- Perform **hot reload / hot restart** without leaving the AI session
- Read **runtime error logs** directly from the running Flutter process

---

### Extending Agent Rules or Skills

To update the AI agent's behavior for this project:

1. **Edit rules** — Modify [`.agents/AGENTS.md`](.agents/AGENTS.md) to add or update enforced coding conventions.
2. **Update the skill** — Modify [`.agents/skills/coozy-the-cafe/SKILL.md`](.agents/skills/coozy-the-cafe/SKILL.md) to document new modules, patterns, or developer workflows.
3. Changes are picked up automatically on the next Antigravity session — no restart needed.

---

## 🔌 Backend API Specification

For teams building or connecting a cloud/edge server backend, [`BACKEND_API_SPECIFICATION.md`](BACKEND_API_SPECIFICATION.md) (`v2.7.0-PROD`) documents the complete REST & WebSocket contract aligned with the companion Rust backend (`coozy_backend` migration `v016`, OpenAPI 3.1.0 & Postman v2.1 collection) and the Go / PostgreSQL / Redis reference architecture — including request/response envelopes, idempotency headers, KDS WebSockets, checkout & split-bill calculation endpoints, 6-state walk-in waitlist & table occupancy integration, Drift v3 menu duration/variation fields (`duration` minutes + `durationSeconds`, nullable variation `name`, text `quantity`, flexible `foodType`), 30-scope client / 33-permission backend RBAC matrix (`chef` `sold_out:write`, `waiter` `reservations:write`, owner/superuser-only `activity:delete`), tier-scoped `user_activity_logs` & chunked `/activity-logs` sync, 21 BI report endpoints + 9 bounded drill-down ledgers, hardened delta-cursor/chunk sync across all 32 entity keys + `VOID`/`REFUND` mutations, `CZBK2`/`CZBK3` backup & Phase 3 security hardening, and the strictly device-local `ai_assistant` boundary.

---

## ⚡ Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.50.4`)
- Dart SDK (`>= 3.14.4 < 4.0.0`)
- Android Studio, VS Code, or Google Antigravity IDE
- Google Chrome (for web testing) or Android/iOS/Linux target runner

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yazaddumasia/coozy_the_cafe.git
   ```

2. **Navigate to the project directory:**
   ```bash
   cd coozy_the_cafe
   ```

3. **Install dependencies:**
   ```bash
   flutter pub get
   ```

4. **Run code generation (required after clone or Drift schema / asset changes):**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

5. **(Optional for Web) Synchronize Drift Web Worker & SQLite3 WASM assets:**
   ```bash
   dart run scripts/sync_drift_web_assets.dart
   ```

6. **Run the application:**
   ```bash
   # Run on connected desktop or mobile device
   flutter run

   # Or run on Chrome with WebAssembly
   flutter run -d chrome --wasm
   ```

   > **Local Evaluation Login**: The login form pre-seeds default test superuser credentials (`admin@coozy.com` / `Admin@123456`) for local development and demo evaluation, and `SplashPageActions` pre-warms SQLite (`CoozyDatabase.warmUp()`) for fast startup.

7. **Production Builds:**
   ```bash
   # WebAssembly production build (used by GitHub Pages workflow)
   flutter build web --wasm --release --tree-shake-icons --base-href /coozy_the_cafe/

   # Android release APK
   flutter build apk --release --tree-shake-icons
   ```

---

## 🛠️ Development Environment

- **Flutter Version**: `3.50.4` (stable channel)
- **Dart Version**: `3.14.4`
- **Supported Targets**: Android, iOS, Linux, WebAssembly (`windows/` & `macos/` targets removed)
- **Android Studio**: Rabbit 1 | `2026.2.1`
- **AI Assistant**: Google Antigravity IDE
- **CI/CD**: GitHub Actions (`.github/workflows/deploy.yml` builds WebAssembly with Flutter `3.50.4` and deploys to GitHub Pages on `main`)

---

## 🧪 Quality Assurance & Verification

To run static analysis and execute the business-logic unit test suite:

```bash
# Run static analysis
dart analyze

# Run business-logic unit tests
flutter test
```

### Existing Unit & Widget Test Coverage (`test/`)
- `test/activity_tracking/` — `user_activity_logs` schema & 9-index checks, diff redaction, Tier 1/2/3 visibility & owner/superuser-only delete guards (excluding admin), JSON backup round-trip, `shared.ResponsiveLayout` AM/PM UI & orientation checks, RBAC `UserActivityHistoryView`, and 20-item chunked push/pull sync tests
- `test/ai_assistant/` — Local AI domain, 9-tier RAM catalog & 512 MB headroom scoring, 8 read-only tool executors, policy/PII guardrails, persistence, repository & BLoC tests
- `test/checkout/` — Checkout BLoC, calculator & split-bill allocation tests
- `test/core/` — Routing & checkout settings tests
- `test/inventory_intelligence/` — Stock threshold & alert intelligence business-logic tests
- `test/rbac_management/` — RBAC drift seeding, scope ceilings, multi-user active-session provenance & responsive UI tests
- `test/reports/` — Analytics, BI report & demand-insights repository/cubit business-logic tests
- `test/security/` — Auth/PBKDF2/OTP/router redirect, AES-256-GCM `CZBK2`/`CZBK3` backup crypto, CSV formula neutralization, JSON PII redaction, P2P sync, ESC/POS, path/URL, printer hostname & checkout guard security tests
- `test/synchronise/` — Sync queue, Conflict Center retry/discard rules, delta cursor, dispatcher & Drift real-record sync tests
- `test/waste_and_shelf_count/` — Food waste & batch shelf count business-logic tests

---

## 👥 Contributing

Contributions are welcome. If you would like to improve the project, open a pull request or share feedback.

If you are contributing using Antigravity IDE, the agent automatically follows the project's [`.agents/AGENTS.md`](.agents/AGENTS.md) rules and skill guides — no additional setup needed.

---

## 👤 Author & Maintainer

**Yazad Dumasia**  
- **GitHub**: [@yazaddumasia](https://github.com/yazaddumasia)  
- **Project Repository**: [coozy_the_cafe](https://github.com/yazaddumasia/coozy_the_cafe)  
- **Live Application**: [yazaddumasia.github.io/coozy_the_cafe](https://yazaddumasia.github.io/coozy_the_cafe/)

---

## 📄 License

This project is released into the public domain under **The Unlicense**. See the [LICENSE](LICENSE) file for details.
