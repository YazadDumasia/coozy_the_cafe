# Project Rules for Coozy The Cafe

## 1. Modular Clean Architecture
- Place feature code inside `lib/packages/<feature_name>/` adhering to `data/`, `domain/`, and `presentation/` separation.
- `domain/` must remain pure Dart without UI dependencies. Handle async return values with `Either<Failure, T>`.
- `presentation/`: Organize pages into dedicated screen folders under `presentation/pages/<screen_name>/` containing `<screen_name>.dart`, `<screen_name>_actions.dart`, and a nested `widget/` folder for screen-specific sub-widgets. Shared feature widgets go in dedicated folders under `presentation/widgets/<widget_name>/`.
- **Common Widgets**: Screen-specific widgets live in `presentation/pages/<screen_name>/widget/`. Feature-wide common widgets live in `presentation/widgets/<widget_name>/`. App-wide common widgets shared across features live in `lib/packages/shared/widgets/<widget_name>/`.
- Register all new dependencies in `<feature_name>_injection.dart` and call registration in `lib/injection.dart`.

## 2. Code Generation & Database
- Database models and DAOs live under `lib/packages/database/`.
- When updating Drift tables or mock annotations, run code generation using `dart run build_runner build`.
- **Web Database Synchronization**: Whenever updating Drift database tables, schemas, or assets intended for Web support, synchronize the Drift web assets by running:
  ```bash
  dart run scripts/sync_drift_web_assets.dart
  ```

## 3. State Management & Navigation
- **Avoid `setState`**: Do NOT use `setState` for state management in UI widgets. Use `flutter_bloc` (`Bloc` or `Cubit`) with `Equatable` for feature state, or `ValueNotifier` / `ValueListenableBuilder` for lightweight UI-only state.
- **BLoC & Cubit Structure**: Every BLoC or Cubit must not import its event or state files via `import`. Instead, use `part '<name>_event.dart';` and/or `part '<name>_state.dart';` in the main file and `part of '<name>_bloc.dart';` (or `_cubit.dart`) in the event/state files. Use `sealed class` instead of `abstract class` for main/base event and state classes.
- **BLoC State `copyWith` for Nullable Filters**: When a state field is nullable and `null` represents a valid state (such as `null` representing "All" / no filter selected), using standard `value ?? this.value` prevents resetting the filter back to `null`. Always provide an explicit clearing flag (e.g., `bool clearFilter = false`). Type filter state fields as Enums rather than raw strings to prevent string casing/mismatch bugs. Preserve active search queries and other filters when emitting new filter state in BLoC/Cubit.
- App routes are managed using `go_router` in `package:coozy_the_cafe/packages/core/coozy_core.dart`.

## 4. Localization (i18n)
- String translations are maintained in JSON files under `assets/locale/` (e.g. `locale_en.json`).
- Keys inside `locale_en.json` must be grouped into top-level feature section JSON objects (`table_page`, `customer_page`, `reservation_page`, `order_page`, `menu_item_page`, `combo_page`, `recipes`, `staff_management_page`, `settings_page`, `login_page`, `resgister_page`, `inventory_page`, `purchase_page`, `common`, `utils`, etc.) and sorted alphabetically within each object.
- Parameter placeholders in translation strings must use `${paramName}` syntax (e.g. `${count}`, `${name}`).
- Locale state is controlled via `LocaleCubit` in `package:coozy_the_cafe/packages/shared/coozy_shared.dart`.
- Look up strings using `context.tr(shared.LocaleKeys.<key>, track: shared.TrackConstants.<track>, params: {'paramName': '$val'}) ?? 'Fallback'`, where `track:` matches the section object in `locale_en.json`.
- **Parameter Interpolation (`params:`)**: `AppLocalizations.translate` automatically executes `.replaceAll('\${$paramKey}', paramValue)` internally. Always pass parameters via `context.tr(..., params: {'key': value})` and NEVER call `.replaceAll(...)` on the returned string.
- **Mandatory Proactive Localization on Creation & Modification**: Whenever creating or modifying any screen, page, dialog, or UI component, you MUST proactively audit and localize ALL user-facing text fields (labels, hints, validation messages, error texts, SnackBar/toast contents, button texts, empty state titles/subtitles, segmented control values, and counter badges) as part of the initial implementation without waiting for separate user prompts. Declare the corresponding keys in `assets/locale/locale_en.json` (sorted alphabetically), add getters in `lib/packages/shared/l10n/locale_keys.dart`, and verify/register track constants in `lib/packages/shared/l10n/track_constants.dart`. Never leave raw hardcoded display strings in UI code.

## 5. Performance & Large Dataset Optimization
- **Database & Query Efficiency**: Design Drift DAOs with proper indexing, pagination (`LIMIT` / `OFFSET`), and targeted stream queries to efficiently handle large datasets.
- **UI Performance**: Use lazy list builders (`ListView.builder`, `GridView.builder`) with explicit performance flags (`addAutomaticKeepAlives: false`, `addRepaintBoundaries: true`), pagination, and avoid heavy $O(N^2)$ in-memory operations on the main thread.
- **Async Execution**: Offload heavy computational operations to background isolates (`compute`) to prevent UI jank.
- **Date & Time Utilities**: For any date and time parsing, formatting, or manipulation, always use `DateUtil` from core (`package:coozy_the_cafe/packages/core/coozy_core.dart`); never render raw `DateTime.toString()` or ad-hoc interpolated date strings in UI.
- **Currency, Numbers & Missing Values**: Always format currency via `core.CurrencyFormatter.format(...)`, format counts/quantities with `intl` `NumberFormat` (leaving IDs, order numbers, and years unformatted), apply `FontFeature.tabularFigures()` to live timers/counters and column-aligned totals/tables, and guard nullable or API-backed display strings against `null`, `''`, and `'null'` (falling back to a localized placeholder or hiding the widget).
- **Common Shared Screens (Loading, Error & No Internet)**: Always use shared `LoadingPage` (`shared.LoadingPage()`), `ErrorPage` (`shared.ErrorPage(...)`), and `NoInternetPage` (`shared.NoInternetPage(...)`) from `package:coozy_the_cafe/packages/shared/coozy_shared.dart` for UI loading, error handling, and connectivity loss states. Maintain a theme-aware `ErrorWidget.builder` fallback so release widget errors never render a blank box.

## 6. Testing & Verification
- **Unit Tests Only for Business Logic (No Widget / Full-Fledged Testing)**: Do NOT implement any kind of widget testing or full-fledged integration testing. Only unit test cases for business logic (Domain Use Cases, Repositories, BLoCs/Cubits) are permitted.
- **Ask User question After Code/UI Implementation**: Do NOT implement unit tests automatically while writing features or building UI. At the end of completing the code or UI implementation, ask the user question: *"Do you want to implement unit test cases for the business logic?"* to allow implementation. Based on the user's interaction/response, only implement unit tests if the user confirms and permits it. If the user does not confirm or does not want them, do NOT implement test cases.
- **Write Unit Tests (Only Upon Confirmation)**: If and only if the user explicitly confirms or requests unit tests, write and run unit tests under `test/` for business logic (new use cases, repositories, and BLoCs) using `flutter test`.
- **Large Dataset Testing**: Test business logic against large mock datasets, empty states, and edge cases to ensure scalability and memory stability when unit tests are implemented.

## 7. Theme & UI Design Principles (Light & Dark Mode)
- **Dual-Theme Consideration**: Before implementing any UI design or widget, explicitly consider how it renders in **both Light Theme and Dark Theme**.
- **Use Theme Context**: Avoid hardcoding fixed color values (e.g. `Colors.white`, `Colors.black`, `Colors.grey[200]`). Use theme token properties from `Theme.of(context).colorScheme` or `Theme.of(context).textTheme` so UI components seamlessly adapt to theme changes.
- **Typography Tokens & Text Sizing**: Avoid hardcoding fixed font sizes (e.g. `fontSize: 16`, `fontSize: isMobile ? 15 : 17`). Use standard typography tokens from `Theme.of(context).textTheme` (`titleLarge`, `titleMedium`, `bodyMedium`, `bodySmall`, `labelLarge`, `labelMedium`).
- **Title Wrapping & `.inExpandedRow()`**: For title text in lists, cards, and tiles (e.g. dish names, combo titles, order items) that might squeeze on compact screens or wrap into awkward 5–6 vertical lines, wrap the `Text` widget with `.inExpandedRow()` (from `package:coozy_the_cafe/packages/shared/coozy_shared.dart`) with `maxLines` and `overflow: TextOverflow.ellipsis`. Place auxiliary badges (e.g. discount %, prep time) below the title in a responsive `Wrap` rather than squeezing them into the same tight horizontal row.
- **Modern Color Opacity**: Use Flutter's modern `.withValues(alpha: ...)` API instead of the deprecated `.withOpacity(...)`.
- **AppThemeExtension & Selection Theme**: Leverage `Theme.of(context).extension<shared.AppThemeExtension>()` for custom theme parameters, and keep centralized selection colors in `MaterialTheme` (`textSelectionTheme`) aligned with `Theme.of(context).colorScheme`.

## 8. Form & Input Management (Controllers, FocusNodes & Disposal)
- **Controllers & FocusNodes**: For every form, `TextFormField`, or input control, explicitly create its own `TextEditingController` and `FocusNode`.
- **Proper Initialization**: Explicitly initialize all `TextEditingController`s, `FocusNode`s, initial field values, and focus/change listeners inside `initState()` (or class declaration) to prevent `LateInitializationError` or null dereference.
- **Form Key & Validation**: Use a `GlobalKey<FormState>` for form validation and state management.
- **Proper Resource Disposal**: Always dispose all `TextEditingController`s and `FocusNode`s inside `dispose()` to prevent memory leaks.
- **Keyboard Navigation, Actions & Autofocus**: Wire `FocusNode`s and set `textInputAction` on single-line fields (`TextInputAction.next` for intermediate fields; `TextInputAction.done` / `.search` / `.send` with `onFieldSubmitted` submitting the final field; leave multiline fields at default). Set `autofocus: true` on single-input pages or dialogs.
- **Keyboard Types & Autocorrect**: Set matching `keyboardType` and `autofillHints` on single-line inputs (`TextInputType.numberWithOptions(decimal: true)` for money, `TextInputType.number` for whole quantities). Set `autocorrect: false` (never `enableSuggestions: false`) on non-sentence fields (names, emails, usernames, SKUs, codes, tax IDs).
- **Input Guards & Auth Autofill**: On name fields, preserve diacritics, hyphens, and apostrophes (deny digits, leading spaces, and double spaces rather than restricting to `a-z`), use `TextCapitalization.words`, and `.trim()` on save. Use `PhoneNumberTextFormField` / `MaskTextInputFormatter` (stripping duplicated dial codes on paste/autofill when a prefix/country picker is shown), block/clamp hard-capped numeric amounts via `inputFormatters` where appropriate, and wrap auth forms in `AutofillGroup(onDisposeAction: AutofillContextAction.cancel)` calling `TextInput.finishAutofillContext()` only after authentication succeeds.
- **Keyboard Dismissal & Modal Unfocus**: Set `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag` on scrollable form/search views (except chat-style screens), and call `FocusManager.instance.primaryFocus?.unfocus()` (prefer over `FocusScope.of(context).unfocus()`) before opening any modal, bottom sheet, dialog, or picker.

## 9. Responsive Layout & Adaptive UI Principles (Mobile, Tablet & Web)
- **Multi-Platform Design Consideration**: Every view, screen, and dialog MUST be designed with **Mobile, Tablet, and Web/Desktop** users in mind.
- **Use `shared.ResponsiveLayout`**: Always use `shared.ResponsiveLayout` from `package:coozy_the_cafe/packages/shared/coozy_shared.dart` for building adaptive screen views and components across form factors:
  - **Mobile**: `< 550px` width (`shared.ResponsiveLayout.isMobile(context)`).
  - **Tablet**: `>= 550px` and `< 1200px` width (`shared.ResponsiveLayout.isTablet(context)`).
  - **Desktop / Web**: `>= 1200px` width (`shared.ResponsiveLayout.isDesktop(context)`).
- **Responsive Dialog & Modal Sizing (Mobile vs. Tablet & Web)**:
  - Never fix rigid dimensions on modal dialogs (prevents clipping, overflow, or tiny UI on large browser windows).
  - On **Mobile**, use `shared.showResponsiveModal(...)`, full-screen dialogs (`Dialog.fullscreen`), bottom sheets (`showModalBottomSheet`), or constrain width to `90%-95%` of screen width.
  - On **Tablet & Web/Desktop**, use `shared.showResponsiveModal(...)` or constrain dialog width (e.g., `constraints: BoxConstraints(maxWidth: isDesktop ? 900 : 650, maxHeight: ...)`).
  - Use Web-safe platform-adaptive date/time pickers (`PlatformUtils.isIOS() || PlatformUtils.isMacOS()`, never `dart:io` `Platform.is*`) rather than showing `CupertinoDatePicker` unconditionally on Android/Web/Desktop.
  - Stack side-by-side components vertically on mobile and horizontally on tablet & web/desktop layouts.
  - Ensure interactive elements are keyboard and mouse friendly for web users (scrollbars, hover effects, tab navigation) while supporting touch targets on mobile and tablet.
  - On **Web & Desktop**, disable mobile slide/zoom page transitions (`pageTransitionsTheme` / `GoRouter` `pageBuilder`), register every new route's title in `AppRouteName.getTitleForRouteName(...)` (consumed by `AppWebTitleObserver`), and maintain `#app-loading-indicator` plus Open Graph / Twitter share-card metadata in `web/index.html`.

## 10. Empty Views & View Modularization (Separate Files & Component Breakdown)
- **Separate File for Empty Views**: Every screen, list, table, or chart that presents an empty state MUST have its empty view defined in its own dedicated, standalone file (e.g., `<screen_or_feature>_empty_view.dart`) placed inside the screen's `widget/` folder or the feature's `presentation/widgets/` directory. Never inline raw, ad-hoc empty texts, icons, or placeholders directly inside screen or chart build methods.
- **Break Down Large Views**: Decompose monolithic page widgets and complex views into focused, modular sub-widgets across separate files (e.g., headers, filters, data lists, tables, charts, and empty views) to keep individual screen files maintainable, readable, and clean.
- **Empty View Standard & Polish**: Design empty views with dual-theme compatibility (Light & Dark), visual iconography, clear headline and descriptive subtitle from localization, responsive padding, and actionable buttons (e.g. Refresh, Clear Filters, or Add New Item) where applicable.

## 11. Scrolling, Media, Tap Targets & UX Polish
- **Scrollable Safe-Area Handling**: Never clip the bottom of a full-screen vertical scrollable with `SafeArea(bottom: true)`. When top/side safe insets are needed (e.g., screens without an `AppBar`), use `SafeArea(bottom: false)` and append dynamic bottom padding sized via `MediaQuery.viewPaddingOf(context).bottom` (using at least `16` or existing list padding) so content scrolls behind the system navigation bar.
- **Edge-to-Edge Horizontal Lists**: When a page contains horizontal lists, leave the outer vertical scroll view free of horizontal padding; apply horizontal padding to individual vertical sections and inside the horizontal list itself (optionally pairing with a `ShaderMask` edge fade), and call `Scrollable.ensureVisible` when selecting items in custom horizontal chip/tab bars.
- **Scrollbars, `PrimaryScrollController` & Tab Reselect**: Wrap vertical scrollables (excluding `PageView` and wheel pickers) in `Scrollbar` sharing any custom `ScrollController`. Provide custom vertical `ScrollController`s inside a `Scaffold` via `PrimaryScrollController` so iOS status-bar tap-to-top keeps working, and scroll back to top when tapping an already-selected `BottomNavigationBar` item.
- **Network Images & Asset Preloading**: Never use bare `Image.network`. Use `CachedNetworkImage` (`cached_network_image_ce`, using `errorBuilder:` rather than deprecated `errorWidget:`) with a theme-aware placeholder/shimmer, subtle broken-image icon fallback, and `memCacheWidth` when fixed width is known. Always reserve space before load (`AspectRatio`, explicit `width` + `height`, or `Expanded` in a bounded-height parent), and keep bundled image assets precached via `SplashPageActions.preloadImages`.
- **Tap Targets, Haptics & External Integrations**: Set `behavior: HitTestBehavior.opaque` on `GestureDetector`s with `onTap` (or `.translucent` only when widgets beneath also need hits) so padding and `Row`/`Column` gaps are tappable, or use `InkWell` with `.inMartialInkwell()`. Use subtle `HapticFeedback` on key mobile moments (tab switches, toggles, submit success/error), launch external/social links with `LaunchMode.externalApplication`, and reschedule local notifications (`flutter_timezone`) if the timezone changes on resume.
