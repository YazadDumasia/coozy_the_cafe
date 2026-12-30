---
name: coozy-the-cafe
description: Guidelines, Clean Architecture standards, Drift database patterns, GetIt dependency injection, BLoC state management, responsive main-page views (ResponsiveLayout and OrientationBuilder), and developer workflows for the Coozy The Cafe Flutter project.
---

# Coozy The Cafe - Agent Skill Guide

This skill provides architectural rules, coding standards, modular package patterns, and workflow guidelines for working on **Coozy The Cafe**, a modular Flutter cafe management application.

---

## 1. Project Architecture & Modular Layout

`coozy_the_cafe` follows a **Modular Clean Architecture** pattern. The root application logic is split into self-contained feature packages inside `lib/packages/`.

```
lib/
├── main.dart                  # Application entry point & theme/router initialization
├── injection.dart             # Central Dependency Injection coordinator
└── packages/                  # Feature & Core Modules
    ├── core/                  # Shared utilities, failure types, base classes, DI instance (sl)
    ├── database/              # Drift ORM tables, DAOs, helpers, & web sync scripts
    ├── shared/                # Common UI widgets, design system components, shared themes
    ├── auth/                  # Authentication module
    ├── business_profile/      # Cafe branding, legal tax IDs & currency configuration
    ├── checkout/              # Order checkout & billing processing
    ├── combo_engine/          # Meal combos, bundle pricing, reorder & item pickers
    ├── customer/              # Customer management module
    ├── expenditure/           # Expense tracking & financial logs
    ├── home_page/             # Dashboard and home navigation
    ├── inventory/             # Inventory and stock management
    ├── inventory_intelligence/# Low stock alerts, min-max thresholds & reorders
    ├── invoice_management/    # Invoices & billing receipts
    ├── kitchen_management/    # Kitchen display system (KDS) & order queue
    ├── menu_category/         # Menu category features
    ├── menu_subcategory/      # Menu subcategory features
    ├── menu_item/             # Menu item catalog
    ├── order_management/      # Order lifecycle & history
    ├── purchase/              # Purchase orders and supplier logs
    ├── recipes/               # Recipe management
    ├── reports/               # Sales trends, analytics & stock adjustment reports
    ├── reservation/           # Table reservation management
    ├── settings/              # Application settings & configurations
    ├── sold_out_board/        # Quick daily sold-out board for menu items & variations
    ├── staff_management/      # Staff roles and scheduling
    ├── table_management/      # Dining table layout and status tracking
    ├── void_refund_log/       # Cancelled item, order void, & refund reason history log
    ├── waiter_order_placement/# POS / Waiter order taking flow
    ├── walk_in_waitlist/      # Walk-in guest waiting queue & quick table seating
    └── waste_and_shelf/       # Food waste logging & quick end-of-day shelf counts
```

---

## 2. Feature Package Structure

Each feature package inside `lib/packages/<feature_name>/` must strictly separate concerns into three layers:

```
lib/packages/<feature_name>/
├── data/
│   ├── datasources/           # Local (Drift DAOs) & Remote data sources
│   ├── models/                # Data Transfer Objects (DTOs) with JSON/Drift mapping
│   └── repositories/          # Implementations of domain repository contracts
├── domain/
│   ├── entities/              # Pure Dart business objects
│   ├── repositories/          # Abstract repository interfaces
│   └── usecases/              # Single-responsibility business use cases
├── presentation/
│   ├── bloc/                  # Feature-wide BLoC / Cubit state management
│   ├── pages/                 # Screen folders (broken down per screen for easy navigation)
│   │   └── <screen_name>/     # Dedicated folder per screen
│   │       ├── <screen_name>.dart         # Main Screen UI widget
│   │       ├── <screen_name>_actions.dart # Screen actions / logic mixin
│   │       ├── cubit/                     # Page-specific Cubit (if needed)
│   │       └── widget/                    # Sub-widgets specific to this screen
│   ├── widgets/               # Feature-wide common widgets (broken down per widget)
│   │   └── <widget_name>/     # Dedicated folder per feature-wide common widget
│   │       ├── <widget_name>.dart         # Main widget implementation
│   │       └── widget/                    # Sub-components specific to this widget (if any)
│   └── navigation/            # Feature route definitions and arguments
├── <feature_name>.dart        # Barrel file exporting public surfaces
└── <feature_name>_injection.dart # Dependency injection registration function
```

### Layer & Widget Placement Rules:
- **Domain Layer**: Must be pure Dart code (no Flutter or UI dependencies). Uses `dartz` (`Either<Failure, T>`) for functional error handling.
- **Data Layer**: Implements domain contracts. Handles Drift database calls, JSON serialization, and data mapping to domain entities.
- **Presentation Layer**: Consumes Use Cases via BLoCs/Cubits. Renders Flutter UI and reacts to state changes.
  - **Screen-Specific Widgets**: Sub-widgets used ONLY by a single screen must be placed inside `presentation/pages/<screen_name>/widget/`.
  - **Feature-Common Widgets**: Widgets shared across multiple screens in the SAME feature must be placed inside `presentation/widgets/<widget_name>/`.
  - **App-Wide Common Widgets**: Widgets shared across MULTIPLE features across the entire app must be placed inside `lib/packages/shared/widgets/<widget_name>/`.
  - **Empty Views & Component Breakdown**: Always break down monolithic screens into modular sub-widgets in separate files (e.g. `<screen_name>_empty_view.dart`, charts, filters, tables). Empty states must never be inlined as raw text or ad-hoc widgets directly inside main screen or chart build methods.





---

## 3. Dependency Injection (GetIt)

The project uses `get_it` for service location via the global instance `sl` defined in `package:coozy_the_cafe/packages/core/coozy_core.dart`.

### Modular Registration Pattern:
Each package defines a `register<Package>Dependencies(GetIt sl)` function in `<feature_name>_injection.dart`:

```dart
// Example: reservation_injection.dart
import 'package:get_it/get_it.dart';

void registerReservationDependencies(GetIt sl) {
  // BLoCs (Factory)
  sl.registerFactory(() => ReservationBloc(getReservations: sl(), createReservation: sl()));

  // Use Cases (Lazy Singleton)
  sl.registerLazySingleton(() => GetReservations(sl()));
  sl.registerLazySingleton(() => CreateReservation(sl()));

  // Repositories (Lazy Singleton)
  sl.registerLazySingleton<ReservationRepository>(
    () => ReservationRepositoryImpl(localDataSource: sl()),
  );

  // Data Sources / DAOs (Lazy Singleton)
  sl.registerLazySingleton(() => ReservationDao(sl()));
}
```

All package registrations are called inside `lib/injection.dart` during app initialization.

---

## 4. Database & Drift ORM Standards

- **Database Framework**: `drift` / `drift_flutter` with SQLite.
- **Location**: Database schemas and DAOs live under `lib/packages/database/`.
- **Code Generation**: Run `dart run build_runner build --delete-conflicting-outputs` whenever modifying Drift tables (`.drift` files or `@DataClassName` annotations).
- **Web Sync**: Web storage compatibility is managed via `scripts/sync_drift_web_assets.dart`. Run:
  ```bash
  dart run scripts/sync_drift_web_assets.dart
  ```
  whenever updating database schemas or assets intended for Web support.

---

## 5. Coding & State Management Standards

1. **State Management (No `setState`)**:
   - **Do NOT use `setState`** for state management.
   - Use `flutter_bloc` (`Bloc` or `Cubit`) with `Equatable` for business logic & screen state management.
   - **BLoC & Cubit Structure**: Do NOT import event or state files into BLoC/Cubit. Use `part '<name>_event.dart';` / `part '<name>_state.dart';` in main file, `part of '<name>_bloc.dart';` in event/state files, and `sealed class` instead of `abstract class` for base event/state classes.
   - Use `ValueNotifier` / `ValueListenableBuilder` for transient, lightweight widget UI state.
   - **BLoC State `copyWith` for Nullable Filters**: When a state field is nullable and `null` represents a valid state (such as `null` meaning "All" / no filter selected), standard `value ?? this.value` prevents clearing the field back to `null`. Always provide an explicit clearing parameter (e.g. `bool clearFilter = false`, or a sentinel wrapper):
     ```dart
     MyLoadedState copyWith({
       List<Item>? items,
       FilterEnum? filter,
       bool clearFilter = false,
       String? searchQuery,
     }) {
       return MyLoadedState(
         items: items ?? this.items,
         filter: clearFilter ? null : (filter ?? this.filter),
         searchQuery: searchQuery ?? this.searchQuery,
       );
     }
     ```
   - **Filter State Type Safety (Use Enums, Not Raw Strings)**: For filtering by category, status, or severity, type state fields as enums directly (e.g. `final AlertSeverity? filterSeverity;`) instead of raw strings. Comparing enums avoids subtle string casing/formatting bugs (`'out_of_stock'` vs `'outOfStock'`).
   - **Preserve Unchanged Query/Filter Parameters in BLoC/Cubit**: When emitting filtered state in cubits/blocs, do not let one filter reset another. Keep the active `searchQuery` when changing filters (`searchQuery: query ?? current.searchQuery`), and vice-versa.
2. **Error Handling**:
   - Repository methods return `Future<Either<Failure, T>>` or `Stream<Either<Failure, T>>`.
   - Use pre-defined `Failure` classes in `lib/packages/core/`.
3. **Immutability**:
   - Entities and States should be immutable with `copyWith` helpers.
4. **Navigation**:
   - Deep-linking and declarative routing handled via `go_router`.

5. **Localization (i18n)**:
   - Managed via `LocaleCubit` in `package:coozy_the_cafe/packages/shared/coozy_shared.dart`.
   - Translation strings are stored in `assets/locale/locale_<lang>.json` (e.g., `locale_en.json`). Keys are grouped into top-level feature section JSON objects (`table_page`, `customer_page`, `reservation_page`, `order_page`, `menu_item_page`, `combo_page`, `recipes`, `staff_management_page`, `settings_page`, `login_page`, `resgister_page`, `inventory_page`, `purchase_page`, `common`, `utils`, etc.) and sorted alphabetically within each object.
   - Parameter placeholders in translation strings must use `${paramName}` syntax (e.g. `${count}`, `${name}`).
   - Use `context.tr(...)` with `shared.LocaleKeys` and matching `shared.TrackConstants`:
     ```dart
     context.tr(
       shared.LocaleKeys.loginViaFacebookTooltip,
       track: shared.TrackConstants.loginPageTrack,
     ) ?? 'Login Via Facebook'
     ```
   - **Passing Parameters with `params:` (Do NOT use `.replaceAll`)**: `AppLocalizations.translate` automatically executes `.replaceAll('\${$paramKey}', paramValue)` under the hood for all entries in the `params` map. Therefore, ALWAYS pass dynamic parameters via `context.tr(..., params: {'key': value})` and NEVER call `.replaceAll(...)` on the returned string:
     ```dart
     context.tr(
       shared.LocaleKeys.comboFormDialogItemsSelectedCount,
       track: shared.TrackConstants.comboPageTrack,
       params: {"count": "$count"},
     ) ?? '$count items selected in this bundle.'
     ```
   - **Mandatory Proactive Localization on Creation & Modification**: Whenever creating or modifying any screen, dialog, form, or UI component, you MUST proactively audit and localize EVERY user-facing string (including labels, hints, validation messages, error texts, SnackBar/toast contents, button texts, empty state titles/subtitles, segmented control values, and counter badges) without needing a separate user prompt. Declare the corresponding keys in `assets/locale/locale_en.json` (sorted alphabetically), add getter definitions in `lib/packages/shared/l10n/locale_keys.dart`, and add/verify track identifiers in `lib/packages/shared/l10n/track_constants.dart`. Never leave raw hardcoded strings in UI widgets.
6. **Performance & Large Dataset Optimization**:
   - **Pagination & Querying**: Implement pagination (`LIMIT`/`OFFSET`) in Drift DAOs for large tables (menu items, transactions, orders).
   - **Lazy Rendering**: Use `ListView.builder` / `GridView.builder` with `addAutomaticKeepAlives: false` and `addRepaintBoundaries: true` to prevent unnecessary repaints and reduce RAM usage.
   - **Isolate Offloading**: Offload heavy data processing, parsing, or filtering to background isolates (`compute`) to keep the main UI thread at 60/120 FPS.
   - **Date & Time Formatting**: For all date and time operations, use `DateUtil` from core (`package:coozy_the_cafe/packages/core/coozy_core.dart`); never display raw `DateTime.toString()` or manual `'${d.day}/${d.month}/${d.year}'` strings in UI.
   - **Currency, Numbers & Missing-Value Guards**: Always format currency via `core.CurrencyFormatter.format(...)` and counts/metrics with `intl` `NumberFormat` (leaving IDs, order numbers, and years unformatted). Apply `FontFeature.tabularFigures()` to live timers/counters and column-aligned totals/tables (avoid inside prose sentences). Never render `null`, `''`, or `'null'` in UI text; guard values before display and fall back to a localized placeholder or omit the widget:
     ```dart
     // Guard nullable / serialized "null" strings
     final hasNote = note != null && note.isNotEmpty && note != 'null';

     // Align tabular figures in counters, timers, and totals
     Text(
       core.CurrencyFormatter.format(value: total),
       style: Theme.of(context).textTheme.titleMedium?.copyWith(
         fontFeatures: const [FontFeature.tabularFigures()],
       ),
     )
     ```
   - **Common Shared Screens**: Use `shared.LoadingPage()`, `shared.ErrorPage(...)`, and `shared.NoInternetPage()` exported from `package:coozy_the_cafe/packages/shared/coozy_shared.dart` for consistent loading, error handling, and offline state rendering across the app. Maintain a theme-aware `ErrorWidget.builder` fallback so widget build errors never render a blank box in release builds.

7. **Testing & Quality Assurance**:
   - **Unit Tests Only for Business Logic (No Widget / Full-Fledged Testing)**: Do NOT implement any kind of widget testing or full-fledged integration testing. Only unit test cases for business logic (Domain Use Cases, Repositories, BLoCs/Cubits) are permitted.
   - **Ask User questions After Feature Implementation**: Do NOT write unit tests automatically while building features or UI. At the end of completing the code and UI implementation, ask the user question: *"Do you want to implement unit test cases for the business logic?"* to allow implementation. Based on the user's interaction/response, only proceed with implementing unit test cases if the user allows and confirms it. If declined or not requested, do NOT implement test cases.
   - When confirmed by the user, write unit tests for business logic (Domain Use Cases, Repositories, and BLoCs) using `package:flutter_test` / `package:test`.
   - Generate test mocks with `mockito` via `dart run build_runner build`.
   - Validate performance under stress testing with large mock dataset fixtures when unit tests are implemented.
8. **Theme & Dual-Mode UI Principles (Light & Dark Theme)**:
   - **Pre-Design Consideration**: Before implementing any layout or widget design, evaluate how colors, contrasts, borders, and shadows appear in **both Light Mode and Dark Mode**.
   - **Dynamic Theme References**: Never hardcode static color literals (`Colors.white`, `Colors.black`, `#FFFFFF`). Always reference `Theme.of(context).colorScheme` or `Theme.of(context).textTheme`.
   - **Typography Tokens & Text Sizing**: Avoid hardcoding fixed font sizes (e.g. `fontSize: 16`, `fontSize: isMobile ? 15 : 17`). Use standard typography tokens from `Theme.of(context).textTheme` (e.g. `titleLarge`, `titleMedium`, `bodyMedium`, `bodySmall`, `labelLarge`, `labelMedium`).
   - **Title Wrapping & `.inExpandedRow()`**: For title text in lists, cards, and tiles (e.g., dish names, combo titles, receipt headers) that might squeeze on compact screens or wrap into awkward 5–6 vertical lines, wrap the `Text` widget with `.inExpandedRow()` (from `package:coozy_the_cafe/packages/shared/coozy_shared.dart`) and provide `maxLines` with `overflow: TextOverflow.ellipsis`. Badges and auxiliary tags should sit below the title in a responsive `Wrap` rather than competing with the title in the same tight horizontal row.
   - **Modern Color Opacity**: Use Flutter's modern `.withValues(alpha: ...)` API instead of the deprecated `.withOpacity(...)`.
   - **Theme Extensions & Selection Colors**: Utilize `AppThemeExtension` via `Theme.of(context).extension<shared.AppThemeExtension>()` for custom radii, elevation, or brand colors, and keep centralized `textSelectionTheme` in `MaterialTheme` (`lib/packages/shared/theme/material_theme.dart`) aligned with `Theme.of(context).colorScheme`.
9. **Form & Input Controller Lifecycle Management**:
   - **Explicit Controllers & FocusNodes**: For every form field (`TextFormField`, text input control), explicitly create its corresponding `TextEditingController` and `FocusNode`.
   - **Proper Initialization**: Explicitly initialize all `TextEditingController`s, `FocusNode`s, initial field values, and listeners in `initState()` (or upon declaration) to avoid `LateInitializationError` or null pointer crashes.
   - **Validation & FormKey**: Manage form state using a dedicated `GlobalKey<FormState>`.
   - **Mandatory Lifecycle Disposal (Audit, Clear, Dispose & Close)**: Check every controller and disposable resource in the widget/state (`TextEditingController`, `FocusNode`, `ScrollController`, `AnimationController`, `TabController`, `PageController`, `ValueNotifier`, `ChangeNotifier`, `StreamController`, `StreamSubscription`, `Timer`, locally owned `Bloc`/`Cubit`, etc.) to ensure nothing is leaked. In `dispose()`, **first call `.clear()`** on controllers that support it (e.g. `TextEditingController`) **then call `.dispose()`** to prevent memory leaks, and **call `.close()` / `.cancel()`** on any stream, controller, subscription, or resource that is no longer used further.
   - **Focus Navigation & Keyboard Actions**: Wire focus nodes and set `textInputAction` on single-line inputs (`TextInputAction.next` on intermediate fields, `TextInputAction.done` / `.search` / `.send` with `onFieldSubmitted` submitting on the final field; leave multiline fields at default so Enter adds a newline). Set `autofocus: true` on single-input pages/dialogs.
   - **Keyboard Types, Autofill & Input Guards**:
     - Match `keyboardType` and `autofillHints` on single-line fields (`TextInputType.emailAddress`, `TextInputType.phone`, `TextInputType.number` for quantities, `TextInputType.numberWithOptions(decimal: true)` for currency/amounts).
     - Set `autocorrect: false` (never `enableSuggestions: false`, which triggers Android password keyboards) on non-sentence fields (names, emails, usernames, SKUs, promo codes, tax IDs).
     - On name fields, preserve diacritics, hyphens, and apostrophes (avoid `a-z`-only filters); block digits, leading spaces, and double spaces instead, use `TextCapitalization.words`, and call `.trim()` when saving.
     - Use `PhoneNumberTextFormField` / `MaskTextInputFormatter` (and strip duplicated dial codes on paste/autofill when a prefix/country picker is present), and block/clamp excess input on hard-capped amount fields via `inputFormatters` where appropriate.
     - Wrap login/sign-up forms in `AutofillGroup(onDisposeAction: AutofillContextAction.cancel)` using `AutofillHints.password` / `AutofillHints.newPassword`, and call `TextInput.finishAutofillContext()` only after authentication succeeds.
   - **Keyboard Dismissal & Modal Unfocus**: Set `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag` on scrollable form/search views (except chat-style views), and unfocus with `FocusManager.instance.primaryFocus?.unfocus()` (prefer over `FocusScope.of(context).unfocus()`) before opening modals, sheets, dialogs, or pickers:
     ```dart
     FocusManager.instance.primaryFocus?.unfocus();
     await shared.showResponsiveModal(context: context, child: const MyPickerSheet());
     ```
10. **Responsive Layout & Adaptive UI Principles (Mobile, Tablet & Web)**:
    - **Multi-Platform & Orientation Mindset**: Always design every screen view, dialog, and component keeping **Mobile, Tablet, and Web/Desktop** users in mind across both **Portrait** and **Landscape** orientations.
    - **Use `shared.ResponsiveLayout` (`lib/packages/shared/widgets/responsive_layout/responsive_layout.dart`)**: Exported via `package:coozy_the_cafe/packages/shared/coozy_shared.dart`, `ResponsiveLayout` uses `LayoutBuilder` (`constraints.maxWidth`) internally and provides width-based breakpoints (plus `MediaQuery`-based static checks):
      - **Breakpoints**:
        - Mobile: `< 550px` (`shared.ResponsiveLayout.isMobile(context)`)
        - Tablet: `>= 550px && < 1200px` (`shared.ResponsiveLayout.isTablet(context)`)
        - Desktop / Web: `>= 1200px` (`shared.ResponsiveLayout.isDesktop(context)`)
      - **Shared Context Helpers (`app_extensions.dart` via `coozy_shared.dart`)**: Reuse `context.width`, `context.height`, `context.safeWidth`, `context.safeHeight`, and `context.isLandscape` rather than duplicating `MediaQuery` calculations.
    - **Main Page Views (`OrientationBuilder` + `shared.ResponsiveLayout`)**: When creating the view for any main page (`<screen_name>.dart`), always pair `OrientationBuilder` with `shared.ResponsiveLayout` (do not replace `OrientationBuilder` with raw `LayoutBuilder` alone, and do not build width-only branches without checking `orientation`):
      - **Why both are required**: `ResponsiveLayout` only evaluates `constraints.maxWidth`. A rotated phone (`~640–932px` wide, `< 500–540px` tall) usually lands in the `tablet` width bucket (`550..1199px`)—or stays `< 550px` in split-screen/heavy notch insets—so `OrientationBuilder` (`orientation == Orientation.landscape`) is required to prevent vertical overflow, compact toolbars, protect horizontal safe areas, and switch between portrait stacked and landscape split/multi-column layouts.
      - **Main Page Pattern** (choose dedicated `widget/<screen>_mobile_layout.dart` / `_tablet_layout.dart` / `_desktop_layout.dart` files for distinct layouts as in `splash_page.dart`/`login_page.dart`, or `_build*` methods when panes share components as in `activity_timeline_page.dart`/`rbac_management_page.dart`):
        ```dart
        // Keep TextEditingController, ScrollController, FocusNode, and BlocProvider
        // in State / above OrientationBuilder so rotation or window resizing never resets state.
        @override
        Widget build(BuildContext context) {
          return OrientationBuilder(
            builder: (context, orientation) {
              final isLandscape = orientation == Orientation.landscape;
              final size = MediaQuery.sizeOf(context);
              final isShortLandscape = isLandscape && context.safeHeight < 500;
              final isPhoneLandscape =
                  isLandscape && size.height < 540 && size.width < 960;

              // Optional early branch when phone landscape needs a compact split workspace
              // instead of a tall tablet layout (e.g., activity_timeline_page.dart).
              if (isPhoneLandscape) {
                return _buildCompactSplitLayout(
                  context,
                  isShortLandscape: isShortLandscape,
                );
              }

              return shared.ResponsiveLayout(
                mobile: MyScreenMobileLayout(isLandscape: isLandscape),
                tablet: MyScreenTabletLayout(isLandscape: isLandscape),
                desktop: MyScreenDesktopLayout(isLandscape: isLandscape),
              );
            },
          );
        }
        ```
      - **Orientation & Phone-Landscape Checklist**:
        - **Portrait Mobile (`< 550px`, `Orientation.portrait`)**: Stack content vertically (or push/step navigation) so narrow screens never squeeze multi-pane rows.
        - **Landscape Mobile / Short Viewport (`isLandscape && context.safeHeight < 500`)**: Wrap body content with `SafeArea(top: false, bottom: false, left: isLandscape, right: isLandscape)` to clear side cutouts/notches, tighten `AppBar(toolbarHeight: isShortLandscape ? 48 : null)`, and keep headers/filters scrollable rather than pinning tall static headers above short lists.
        - **Tablet (`550..1199px`) & Desktop/Web (`>= 1200px`)**: Use `isLandscape` to adapt split ratios, column counts, or padding between tablet portrait and tablet landscape, and cap ultra-wide desktop workspaces cleanly with `ConstrainedBox` (e.g. `maxWidth: 1200..1440`).
        - **Sub-widget Orientation**: When `mobile`/`tablet`/`desktop` are extracted into `widget/<screen_name>_*_layout.dart` files, pass `isLandscape` (or `orientation`) from the main page's `OrientationBuilder`, or wrap the rotating sub-region in `OrientationBuilder` inside the layout widget (e.g., `splash_screen_mobile_layout.dart`).
      - **Common Rationalization Trap**: Never skip `OrientationBuilder` assuming "`ResponsiveLayout` already uses `LayoutBuilder`" or "`MediaQuery.sizeOf` handles height". `OrientationBuilder` reacts directly to parent constraint aspect changes (including split-screen and resizable web panes) and enforces explicit portrait/landscape handling at the page root. For `coozy_the_cafe` main pages, this rule intentionally overrides the generic `flutter-build-responsive-layout` skill's guidance against `OrientationBuilder` (`OrientationBuilder` inspects parent `BoxConstraints`, not device sensors).
    - **Responsive Dialog & Modal Sizing (Mobile vs. Tablet & Web)**:
      - Avoid fixed pixel width and height on modal dialogs (prevents clipping, overflow, or miniature windows on web browsers).
      - Prefer `shared.showResponsiveModal(...)` (`coozy_shared.dart`) to automatically present bottom sheets / full-screen dialogs on mobile and width-constrained dialogs on tablet & web/desktop.
      - On **Mobile**: Use bottom sheets (`showModalBottomSheet`), full-screen dialogs (`Dialog.fullscreen`), or dynamic width `MediaQuery.of(context).size.width * 0.95`.
      - On **Tablet & Web/Desktop**: Use `Dialog` or `AlertDialog` with `BoxConstraints(maxWidth: isDesktop ? 900 : 650, maxHeight: ...)` and center content.
      - Use Web-safe platform-adaptive date/time pickers (`PlatformUtils.isIOS() || PlatformUtils.isMacOS()`, never `dart:io` `Platform.is*`) rather than showing `CupertinoDatePicker` unconditionally on Android/Web/Desktop.
      - Use responsive split layouts: side-by-side (Row / Expanded) on desktop & web / tablet, stacked (Column / scrollable ListView) on mobile.
      - Provide keyboard traversal, scroll handling, and pointer/hover states for web browsers while ensuring adequate touch targets for mobile/tablet.
      - On **Web & Desktop**: Disable mobile slide/zoom page transitions (`pageTransitionsTheme` / `GoRouter` `pageBuilder`), register new route titles in `AppRouteName.getTitleForRouteName(...)` (used by `AppWebTitleObserver`), and maintain `#app-loading-indicator` plus Open Graph / Twitter share-card metadata in `web/index.html`.
11. **Empty Views & View Modularization (Separate Files & Component Breakdown)**:
    - **Dedicated File for Empty Views**: Every screen, list, data table, or chart view displaying an empty or no-data state must have its empty view implemented in a dedicated, separate file (e.g. `<screen_name>_empty_view.dart`) inside the screen's `widget/` folder or `presentation/widgets/`. Do not inline raw, ad-hoc empty text, icon, or placeholder widgets directly within the main page or chart build methods.
    - **Modularize Large Views**: Decompose monolithic page widgets into clean, focused sub-widgets in separate files (e.g., headers, filters, data tables, charts, cards, empty views) to keep individual files maintainable, readable, and easy to navigate.
    - **Empty View Standard & Polish**: Design empty views to look polished and intentional with dual-mode theme support (Light & Dark), visual iconography, localized title & descriptive subtitle, responsive layout handling, and optional actionable buttons (e.g., refresh, reset filters, or create record).
12. **Scrolling, Media, Tap Targets & UX Polish**:
    - **Scrollable Bottom Safe Area (`SafeArea(bottom: false)` + `viewPaddingOf`)**: Never clip the bottom of a full-screen vertical scrollable with `SafeArea(bottom: true)`. When top/side safe insets are needed (e.g., screens without an `AppBar`), wrap with `SafeArea(bottom: false)` and append dynamic bottom padding via `MediaQuery.viewPaddingOf(context).bottom`:
      ```dart
      final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
      PrimaryScrollController(
        controller: _scrollController,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Scrollbar(
              controller: _scrollController,
              child: ListView.builder(
                controller: _scrollController,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
                padding: EdgeInsets.only(bottom: bottomInset > 16 ? bottomInset : 16),
                itemCount: items.length,
                itemBuilder: (context, index) => ItemTile(item: items[index]),
              ),
            ),
          ),
        ),
      )
      ```
    - **`Scrollbar`, `PrimaryScrollController` & Tab Reselect**: Wrap vertical scrollables (except `PageView` and wheel pickers) in `Scrollbar`. When a scrollable inside a `Scaffold` uses a custom `ScrollController`, wrap the `Scaffold` in `PrimaryScrollController` (as in `home_screen_drawer.dart`) so iOS status-bar tap-to-top keeps working, and scroll back to top when tapping an already-selected `BottomNavigationBar` item.
    - **Edge-to-Edge Horizontal Lists**: Do NOT put horizontal padding on a page's outer vertical scroll view when it contains horizontal lists; apply horizontal padding per vertical section and inside the horizontal list's `padding` so items scroll to the screen edges. Use subtle edge fades (`ShaderMask`) where appropriate, and call `Scrollable.ensureVisible` when selecting items in custom horizontal tab/chip strips.
    - **Network Images (`CachedNetworkImage` + Pre-Sized Bounds) & Asset Preloading**: Never use bare `Image.network`. Use `CachedNetworkImage` (`cached_network_image_ce`, using `errorBuilder:` rather than deprecated `errorWidget:`) with a theme-aware placeholder/shimmer, subtle broken-image icon fallback (no raw exception text), and `memCacheWidth` when width is known. Always reserve space before load (`AspectRatio`, explicit `width` & `height`, or `Expanded` in a bounded-height parent) and keep new bundled image assets precached via `SplashPageActions.preloadImages`:
      ```dart
      AspectRatio(
        aspectRatio: 16 / 9,
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          memCacheWidth: 800,
          placeholder: (context, _) => ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
          errorBuilder: (context, _, _) => ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Icon(
              Icons.broken_image_outlined,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      )
      ```
    - **Tap Targets, Haptics & External Integrations**:
      - Always pass `behavior: HitTestBehavior.opaque` on `GestureDetector`s with `onTap` (or `.translucent` only when underlying widgets also need taps) so gaps and padding are tappable, or prefer `InkWell` with `.inMartialInkwell()`.
      - Add subtle `HapticFeedback` on key mobile moments (tab switches, toggles, submit success/error).
      - Launch external/social links via `LaunchMode.externalApplication`, and reschedule scheduled local notifications (`flutter_timezone`) when the timezone changes on resume.

---

## 6. Common Developer Workflows

### Running Static Analysis & Code Quality Checks
```bash
flutter analyze
```

### Running Build Runner for Code Generation (Drift, Mocks, etc.)
```bash
dart run build_runner build --delete-conflicting-outputs
```

### Synchronizing Drift Web Assets (For Web SQLite support)
```bash
dart run scripts/sync_drift_web_assets.dart
```

### Running Unit Tests (When Implemented)
```bash
flutter test
```


### Adding a New Feature Step-by-Step
1. Create directory `lib/packages/<new_feature>/` with `data/`, `domain/`, and `presentation/` subdirectories.
2. Define Entities and Repository interface in `domain/`.
3. Implement Repository & Data Source (Drift DAO/Table) in `data/`.
4. Create Use Cases in `domain/usecases/`.
5. Create BLoC/Cubit events, states, and logic in `presentation/bloc/`.
6. Implement Pages & Widgets in `presentation/pages/` and `presentation/widgets/`, ensuring all views and dialogs are localized (`context.tr`), dual-themed (`colorScheme`/`textTheme`), adaptive for **Mobile, Tablet, and Web** across portrait and landscape (`OrientationBuilder` + `shared.ResponsiveLayout` for main page views, and `shared.showResponsiveModal` for dialogs/sheets), and follow the scrolling, media, form UX, and tap-target polish standards above.
7. Create `<new_feature>_injection.dart` and invoke `register<NewFeature>Dependencies(sl)` in `lib/injection.dart`.
8. Create barrel file `<new_feature>.dart` exporting necessary public APIs.
9. Run `flutter analyze` and resolve any warnings/errors before finishing.
10. At the end of completing the feature code and UI, ask the user: *"Do you want to implement unit test cases for the business logic?"*. Based on the user's response, only implement unit tests if the user allows and confirms it.
