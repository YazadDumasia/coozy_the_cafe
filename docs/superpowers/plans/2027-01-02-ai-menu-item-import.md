# AI Menu Item Import & Background Translation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Enable privileged cafe users on Mobile and Web to upload menu photos or multi-page PDFs with one click on the Menu Items screen, run 100% free/open-source/local OCR, vision layout grouping, and background translation (defaulting to English, selectable worldwide), and review/generate `MenuCategory`, `MenuSubcategory`, `MenuItem`, and `MenuItemVariation` records.

**Architecture:** Clean Architecture across three packages: a reusable responsive `MenuSourcePickerSheet` in `shared` (`ImagePicker` system camera + `FilePicker` only on mobile; `DropTarget` + `FilePicker` on Web), an expanded multilingual `Apache-2.0` catalog plus WebGPU/`runStructuredExtraction` support in `ai_assistant`, and a `menu_item` import sub-module (`MenuPdfInspector` using `syncfusion_flutter_pdf` + `pdfrx: ^3.10.0`, `SyncfusionSpatialMenuParser`, `MenuAiJsonParser`, `SaveExtractedMenuUseCase`, `MenuImportCubit`, dialogs, and `MenuItemImportReviewScreen`).

**Tech Stack:** Flutter `3.50.4` / Dart `3.14.4`, `flutter_bloc`, `equatable`, `dartz`, `get_it`, `go_router`, `flutter_edge_ai: ^2.9.7`, `flutter_edge_ai_litertlm: ^1.26.0`, `pdfrx: ^3.10.0` (MIT), `syncfusion_flutter_pdf: ^36.1.30`, `image_picker: ^1.2.4`, `file_picker: ^13.6.2`, `desktop_drop: ^0.8.4`, `flutter_image_compress: ^2.5.2`, `uuid`.

**Spec:** [2027-01-02-ai-menu-item-import-design.md](file:///mnt/f95f0906-7b8a-4314-b3ee-3326098f461f/project/coozy_the_cafe/docs/superpowers/specs/2027-01-02-ai-menu-item-import-design.md)

## Global Constraints

- **SDK & Dependency Hygiene:** Flutter `3.50.4` / Dart `3.14.4`; keep `desktop_drop: ^0.8.4` (`cross_file 0.3.5+5`), keep `syncfusion_flutter_pdf` / `syncfusion_flutter_xlsio` at `36.1.30` (do not bump to `36.1.32`, which breaks `xml 7.2.0`), add `pdfrx: ^3.10.0`, and alias `import 'package:pdfrx/pdfrx.dart' as pdfrx;` to avoid `PdfDocument` symbol collisions with `syncfusion_flutter_pdf`.
- **100% Free, Open-Source & On-Device Privacy:** Use only ungated `Apache-2.0` multilingual models (`Qwen3 0.6B`, `Qwen3.5 0.8B`, `Qwen3.5 0.8B-VL`, `Qwen 2.5 1.5B`, `Qwen2-VL 2B`, `Gemma 4 E2B IT`, `Gemma 4 E4B IT`, `Gemma 4 E2B webGpu`). Zero cloud uploads, zero third-party APIs, zero proprietary OCR SDKs, zero `translator` network scraping.
- **Platform Picker Split:** Mobile (`!kIsWeb`) shows **only two options** (**Camera** via native system `ImagePicker(source: ImageSource.camera)`—never `camera` package—and **File Picker** via `FilePicker`); **no `DropTarget` on mobile**. Web (`kIsWeb`) shows **`DropTarget`** + **File Picker**; no camera option.
- **First-Time-Only Model Download UX & Consent:** Only when no suitable model is installed yet, show an `AlertDialog` with detected RAM tier, exact `.litertlm` filename/size, local privacy guarantee, and embedded `AiPolicyConsent` acknowledgment (calling `acceptPolicyConsent()` on confirm), followed by a live downloading-files progress UI; skip both on subsequent runs.
- **Web Boundary:** Keep `AiAssistantPage` chat disabled on Web (`AiAccessPolicy.canAccess` unchanged); unlock Web strictly via `AiAccessPolicy.canAccessMenuImport` (`DropTarget` + instant zero-download Text-PDF fallback + opt-in `Gemma 4 E2B webGpu` via `WebStorageMode.streaming` OPFS).
- **Role Gate:** Restrict AI Menu Import (`MenuItemListScreen`, `MenuItemRoutes`, `AppRouter.evaluateRedirect`) to `Owner`, `Manager`, `Admin`, and `SuperUser`.
- **Menu Record Business Rules:** `costPrice = double.parse((sellingPrice * 0.70).toStringAsFixed(2))`, default cooking `duration = 5` min (`durationSeconds = null`), nullable `description`, `purchaseUnit = 'Unit'`, `quantity = '1'`, auto-create missing `MenuCategory`/`MenuSubcategory` before inserting items via usecases (preserving `SyncDispatcher`).
- **BLoC, UI, Localization & Disposal Rules:** Use `part` / `part of` + `sealed class` for Cubit/State (no `setState`); `OrientationBuilder` + `shared.ResponsiveLayout` on main pages; `shared.showResponsiveModal` for sheets/dialogs; proactive localization in `assets/locale/locale_en.json` + `locale_keys.dart` + `track_constants.dart`; dual-theme tokens (`colorScheme` / `textTheme` / `.withValues`); separate empty-view file; `.clear()` + `.dispose()` on all controllers.
- **Testing Gate (`.agents/AGENTS.md` §6):** Do NOT implement widget or integration tests; do NOT write business-logic unit tests automatically during code/UI tasks—verify with `dart analyze` + existing tests during implementation, then ask *"Do you want to implement unit test cases for the business logic?"* before executing Task 7 (unit tests).

## Review Focus

*(Note: Per `.agents/AGENTS.md` §6, unit tests for these five focus areas are deferred to gated **Task 7** and only created after UI/code completes and the user explicitly confirms unit test creation.)*

1. **Hybrid/Vector PDF Misclassification:** Designer-exported Canva PDFs or menus with selectable text + tiny green/red Veg/Non-Veg dot PNGs (`>=12 px`) must classify as `imagesAndOcr` (Hybrid) rather than stripping dots under `textOnly`, while ignoring `<12 px` decorative bullets. *(Owned by Task 4; pinned in Task 7 `menu_pdf_inspector_test.dart`.)*
2. **Front/Back Multi-Page Dietary Continuity:** Sequential camera/file images or multi-page PDFs where Page 1 header/cover states `"Non-Veg Menu"` and Page 2 footer/header states `"Veg Menu"` (or vice versa) must propagate and switch `activeFoodType`, `activeCategoryName`, and `activeSubcategoryName` accurately via `MenuExtractionCarryOverContext`. *(Owned by Task 4; pinned in Task 7 `menu_ai_json_parser_test.dart` & `syncfusion_spatial_menu_parser_test.dart`.)*
3. **Malformed AI Output & Missing Web Schema Enforcement:** `ResponseFormat.jsonSchema` is refused on Web (`@litert-lm/core`) and NPU/thinking sessions; `MenuAiJsonParser` must strip markdown fences/thinking tags, repair trailing commas/partial JSON, clamp negative prices, reject missing/zero `sellingPrice` safely, and normalize unknown `foodType` variants. *(Owned by Task 4; pinned in Task 7 `menu_ai_json_parser_test.dart`.)*
4. **Case-Insensitive Category/Subcategory Deduplication:** Extracted headers like `"HOT COFFEES"` or `"  Espresso Bar "` must match existing Drift categories/subcategories case-insensitively before creating new rows so duplicate categories are never inserted mid-batch. *(Owned by Task 5; pinned in Task 7 `save_extracted_menu_usecase_test.dart`.)*
5. **First-Time Policy Consent & Interrupted Download Recovery:** Users entering via `MenuItemListScreen` who never visited `AiAssistantPage` must smoothly accept `AiPolicyConsent` inside the download `AlertDialog`, and cancelling a multi-GB download must reset `MenuImportCubit` cleanly without leaving zombie streams or locked runtime handles. *(Owned by Task 5; pinned in Task 7 `menu_import_cubit_test.dart`.)*

---

## File Structure Map

- **Dependencies & Web Assets:**
  - `pubspec.yaml` — add `pdfrx: ^3.10.0`
  - `web/cache_api.js`, `web/opfs_helper.js` — copied from `flutter_edge_ai`
  - `web/index.html` — load OPFS/Cache scripts, `@litert-lm/core@0.21.0`, update CSP `script-src` & `connect-src`
- **Shared Package (`lib/packages/shared/`):**
  - Create `widgets/menu_source_picker/menu_source_picker_models.dart` — `PickedMenuSource`, `MenuImageSourceFile`, `MenuPdfSourceFile`
  - Create `widgets/menu_source_picker/menu_source_picker_sheet.dart` — Mobile (Camera + File Picker) & Web (`DropTarget` + File Picker)
  - Modify `widgets/widgets.dart` — export picker sheet & models
  - Modify `l10n/locale_keys.dart` & `assets/locale/locale_en.json` — add alphabetized `menu_item_page` & `ai_assistant_page` localization keys
- **AI Assistant Package (`lib/packages/ai_assistant/`):**
  - Modify `ai_assistant_injection.dart` — register `ExtractStructuredMenuUseCase`
  - Modify `domain/entities/ai_ram_tier.dart` — add `AiModelFamily.qwen35`
  - Modify `domain/entities/ai_device_capability.dart` — add `supportsWebGpu`
  - Modify `domain/entities/ai_model_preset.dart` — add `isWebBundle`
  - Modify `domain/services/ai_access_policy.dart` — add `canAccessMenuImport` & `canUseImageAiForMenuImport` (keep `canAccess` unchanged)
  - Modify `domain/services/ai_ram_catalog_service.dart` — filter `isWebBundle` by platform (`isWebPlatform`) & add `recommendedMenuImportPreset`
  - Modify `data/models/ai_model_catalog_data.dart` — add multilingual `Apache-2.0` presets (`qwen3.5-0.8b`, `qwen3.5-0.8b-vl`, `qwen2-vl-2b`, `gemma-4-e2b-it-web-gpu`), update `gemma-4-*` `licenseLabel` to `'Apache-2.0'`
  - Modify `data/datasources/ai_device_capability_datasource.dart` + create `data/datasources/ai_device_capability_web.dart` — WebGPU `navigator.gpu` check via `dart:js_interop`
  - Modify `data/datasources/ai_engine_datasource.dart`, `ai_engine_datasource_factory.dart`, `ai_engine_datasource_io.dart`, `ai_engine_datasource_stub.dart` + create `data/datasources/ai_engine_datasource_web.dart` — add `runStructuredExtraction(...)`, map new `LiteRtLmModels`, implement WebGPU + `WebStorageMode.streaming`
  - Modify `data/repositories/ai_assistant_repository_impl.dart` & `domain/repositories/ai_assistant_repository.dart` + `domain/usecases/ai_assistant_usecases.dart` — expose `extractStructuredMenu(...)` & `ExtractStructuredMenuUseCase`, support Web catalog snapshot cleanly
  - Modify `presentation/pages/ai_assistant/ai_assistant_actions.dart` — handle `AiModelFamily.qwen35` display label
  - Modify `presentation/pages/ai_assistant/widget/ai_policy_consent_view.dart` — support optional read-only modal mode (`isReadOnlyModal`) when opened from download dialog
- **Menu Item Package (`lib/packages/menu_item/`) & Core Navigation:**
  - Create `domain/entities/menu_import_models.dart`
  - Create `domain/services/menu_pdf_inspector.dart`
  - Create `domain/services/syncfusion_spatial_menu_parser.dart`
  - Create `domain/services/menu_ai_json_parser.dart`
  - Create `domain/usecases/save_extracted_menu_usecase.dart`
  - Create `presentation/bloc/menu_import_cubit.dart`, `presentation/bloc/menu_import_state.dart`
  - Create `presentation/pages/menu_item_import/menu_item_import_review_screen.dart`, `menu_item_import_review_actions.dart`, `widget/menu_import_empty_view.dart`, `widget/menu_import_pdf_mode_dialog.dart`, `widget/menu_import_model_download_dialog.dart`, `widget/menu_import_download_progress_view.dart`, `widget/menu_import_item_card.dart`, `widget/menu_import_category_badge_bar.dart`
  - Modify `menu_item_injection.dart`, `presentation/navigation/menu_item_routes.dart`, `presentation/pages/menu_item_list/menu_item_list_screen.dart`, `presentation/pages/menu_item_list/menu_item_list_screen_actions.dart`
  - Modify `lib/packages/core/navigation/app_routes.dart` & `lib/packages/core/navigation/app_router.dart` — add `menuItemImport` route path/title & role/auth redirect

---

### Task 1: Dependencies, Web Assets & Proactive Localization Keys

**Files:**
- Modify: `pubspec.yaml`
- Create: `web/cache_api.js`, `web/opfs_helper.js` (copied from `flutter_edge_ai-2.9.7/web/`)
- Modify: `web/index.html` (CSP `<meta>` tag + script includes)
- Modify: `assets/locale/locale_en.json`
- Modify: `lib/packages/shared/l10n/locale_keys.dart`
- Verify: `lib/packages/shared/l10n/track_constants.dart`

**Interfaces:**
- Consumes: Existing `TrackConstants.menuItemPage` and `TrackConstants.aiAssistantPage` in `lib/packages/shared/l10n/track_constants.dart`.
- Produces: `pdfrx: ^3.10.0` dependency (keeping `desktop_drop: ^0.8.4` with no `cross_file` override and `syncfusion_flutter_*` pinned at `36.1.30`), Web `@litert-lm/core@0.21.0` + OPFS scripts, and all new `LocaleKeys.menuItemPageImport*` / `LocaleKeys.aiAssistant*` keys under `menu_item_page` and `ai_assistant_page`.

- [ ] **Step 1: Add `pdfrx: ^3.10.0` to `pubspec.yaml` and run `flutter pub get`**
  Add `pdfrx: ^3.10.0` below `syncfusion_flutter_pdfviewer` in `pubspec.yaml` (preserving `desktop_drop: ^0.8.4` with no `cross_file` override, and keeping `syncfusion_flutter_pdf` / `syncfusion_flutter_xlsio` at `36.1.30` in `pubspec.lock`). Run `flutter pub get` and verify exit code `0`.
- [ ] **Step 2: Copy `cache_api.js` and `opfs_helper.js` into `web/` and update `web/index.html`**
  Verify the exact JS global/init snippet inside `/home/yazad/.pub-cache/hosted/pub.dev/flutter_edge_ai-2.9.7/` and `/home/yazad/.pub-cache/hosted/pub.dev/flutter_edge_ai_litertlm-1.26.0/lib/src/web/`. Copy `cache_api.js` and `opfs_helper.js` from `flutter_edge_ai-2.9.7/web/` to `web/`. In `web/index.html`, update the CSP `<meta>` tag (`script-src` adding `https://cdn.jsdelivr.net` alongside `'wasm-unsafe-eval'`, and `connect-src` permitting `.litertlm` CDN/HuggingFace downloads), add `<script src="cache_api.js"></script>`, `<script src="opfs_helper.js"></script>`, and the `<script type="module">` snippet initializing `window.litertLmReady` from `https://cdn.jsdelivr.net/npm/@litert-lm/core@0.21.0/+esm`. Verify `pdfrx` WASM modules work cleanly under CSP on Web.
- [ ] **Step 3: Add sorted localization keys to `assets/locale/locale_en.json` and `lib/packages/shared/l10n/locale_keys.dart`**
  Verify `TrackConstants.menuItemPage` and `TrackConstants.aiAssistantPage` in `track_constants.dart`. Add alphabetized keys under `"menu_item_page"` (picker titles/subtitles for Camera & File Picker & Web DropTarget, auto-focus camera tip, sequential `"Add Another Page"` CTA, Mode 2 PDF dialog labels/stats/override warning, first-time model download `AlertDialog` labels, live download progress labels, 2 GB low-RAM & WebGPU unavailable notices, target language selector label, draft review screen labels, `[New]` category/subcategory badges, Veg/Non-Veg/cost-price/5-min labels, empty view strings, error/success messages) and `"ai_assistant_page"` (`ai_assistant_unsupported_webgpu` etc.), plus matching `static const String` getters in `LocaleKeys`.
- [ ] **Step 4: Run `dart analyze` and baseline AI unit test**
  Run: `dart analyze && flutter test test/ai_assistant/ai_domain_and_catalog_test.dart` $\rightarrow$ Expected: `No issues found!` and `All tests passed!`.

---

### Task 2: Reusable Cross-Platform Source Picker (`MenuSourcePickerSheet`) in `shared`

**Files:**
- Create: `lib/packages/shared/widgets/menu_source_picker/menu_source_picker_models.dart`
- Create: `lib/packages/shared/widgets/menu_source_picker/menu_source_picker_sheet.dart`
- Modify: `lib/packages/shared/widgets/widgets.dart`

**Interfaces:**
- Consumes: Task 1 (`LocaleKeys` under `TrackConstants.menuItemPage`), `shared.showResponsiveModal`, `desktop_drop: ^0.8.4`, `image_picker: ^1.2.4`, `file_picker: ^13.6.3`.
- Produces:
  - `sealed class PickedMenuSource extends Equatable` (`PickedMenuImages(List<MenuImageSourceFile> files)`, `PickedMenuPdf(MenuPdfSourceFile file)`)
  - `class MenuImageSourceFile extends Equatable { final Uint8List bytes; final String fileName; }`
  - `class MenuPdfSourceFile extends Equatable { final Uint8List bytes; final String fileName; }`
  - `Future<PickedMenuSource?> showMenuSourcePickerSheet(BuildContext context)` (exported via `widgets.dart` / `coozy_shared.dart`)

- [ ] **Step 1: Define `PickedMenuSource`, `MenuImageSourceFile`, and `MenuPdfSourceFile` in `menu_source_picker_models.dart`**
  Use `Uint8List` + `String fileName` + `Equatable` (pure Flutter foundation + `equatable`, zero `dart:io` imports so Web compiles cleanly).
- [ ] **Step 2: Implement `MenuSourcePickerSheet` and `showMenuSourcePickerSheet` in `menu_source_picker_sheet.dart`**
  - Call `FocusManager.instance.primaryFocus?.unfocus()` before opening `shared.showResponsiveModal<PickedMenuSource>`.
  - **Mobile (`!kIsWeb`)**: Render strictly two options (no `DropTarget`):
    1. **Camera**: `ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 92, maxWidth: 2048, maxHeight: 2048)` with a short localized hint encouraging sharp auto-focused phone camera capture and sequential Front/Back shots; after capturing image 1, offer `"Add Another Page"` (appends to ordered `List<MenuImageSourceFile>`) or `"Continue"` (pops with `PickedMenuImages`).
    2. **File Picker**: `FilePicker.pickFiles(allowMultiple: true, withData: true, type: FileType.custom, allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'])`. If a single `.pdf` is selected, return `PickedMenuPdf`; otherwise return ordered `PickedMenuImages`. Reject mixed PDF + image selections cleanly with a localized `SnackBar`.
  - **Web (`kIsWeb`)**: Render **`DropTarget`** (`desktop_drop` `0.8.4` `onDragEntered`/`onDragExited`/`onDragDone`) drag-and-drop card + **Browse Files** button (`FilePicker.pickFiles(...)`). Validate extensions (`.pdf` or image extensions) and reject empty/invalid files gracefully with localized feedback.
  - Ensure all `ValueNotifier`s (`_isDraggingNotifier`, `_capturedPagesNotifier`, `_isReadingFilesNotifier`) are disposed properly, colors/typography come strictly from `Theme.of(context)` + `.withValues(alpha: ...)`, and tap targets use `InkWell` or `HitTestBehavior.opaque`.
- [ ] **Step 3: Export `menu_source_picker_models.dart` and `menu_source_picker_sheet.dart` from `lib/packages/shared/widgets/widgets.dart`**
  Verify `lib/packages/shared/coozy_shared.dart` exports `widgets/widgets.dart`.
- [ ] **Step 4: Run `dart analyze lib/packages/shared`**
  Expected: `No issues found!`.

---

### Task 3: AI Catalog Expansion, `RunStructuredExtraction`, WebGPU Support & Access Policy

**Files:**
- Modify: `lib/packages/ai_assistant/ai_assistant_injection.dart`
- Modify: `lib/packages/ai_assistant/domain/entities/ai_ram_tier.dart`
- Modify: `lib/packages/ai_assistant/domain/entities/ai_device_capability.dart`
- Modify: `lib/packages/ai_assistant/domain/entities/ai_model_preset.dart`
- Modify: `lib/packages/ai_assistant/domain/services/ai_access_policy.dart`
- Modify: `lib/packages/ai_assistant/domain/services/ai_ram_catalog_service.dart`
- Modify: `lib/packages/ai_assistant/data/models/ai_model_catalog_data.dart`
- Modify: `lib/packages/ai_assistant/data/datasources/ai_device_capability_datasource.dart`
- Create: `lib/packages/ai_assistant/data/datasources/ai_device_capability_web.dart`
- Modify: `lib/packages/ai_assistant/data/datasources/ai_engine_datasource.dart`
- Modify: `lib/packages/ai_assistant/data/datasources/ai_engine_datasource_factory.dart`
- Modify: `lib/packages/ai_assistant/data/datasources/ai_engine_datasource_io.dart`
- Create: `lib/packages/ai_assistant/data/datasources/ai_engine_datasource_web.dart`
- Modify: `lib/packages/ai_assistant/data/datasources/ai_engine_datasource_stub.dart`
- Modify: `lib/packages/ai_assistant/domain/repositories/ai_assistant_repository.dart`
- Modify: `lib/packages/ai_assistant/data/repositories/ai_assistant_repository_impl.dart`
- Modify: `lib/packages/ai_assistant/domain/usecases/ai_assistant_usecases.dart`
- Modify: `lib/packages/ai_assistant/presentation/pages/ai_assistant/ai_assistant_actions.dart`

**Interfaces:**
- Consumes: Task 1 (Web OPFS/`@litert-lm/core` setup), existing `AiAssistantRepository`, `AiModelCatalogData`, `AiAccessPolicy`, `FlutterEdgeAi` / `LiteRtLmEngine` / `LiteRtLmModels`.
- Produces:
  - `AiAccessPolicy.canAccessMenuImport({required String? userRole, required bool isSuperUser}) -> bool`
  - `AiAccessPolicy.canUseImageAiForMenuImport(AiDeviceCapability capability) -> bool`
  - `AiRamCatalogService.evaluatePresets(List<AiModelPreset> presets, AiRamTier deviceTier, {bool isWebPlatform = false}) -> List<AiEvaluatedModelPreset>`
  - `AiRamCatalogService.recommendedMenuImportPreset({required List<AiEvaluatedModelPreset> evaluated, required bool needsVision}) -> AiEvaluatedModelPreset?`
  - `AiEngineDataSource.runStructuredExtraction({required String systemInstruction, required String userPrompt, required AiInferenceBackend preferredBackend, required AiModelPreset? activePreset, bool supportsGpu = true, Uint8List? imageBytes, Map<String, dynamic>? jsonSchema}) -> Future<String>`
  - `AiAssistantRepository.extractStructuredMenu({required String systemInstruction, required String userPrompt, Uint8List? imageBytes, Map<String, dynamic>? jsonSchema, bool requireVision = false}) -> Future<Either<Failure, String>>`
  - `ExtractStructuredMenuUseCase` registered in `ai_assistant_injection.dart`

- [ ] **Step 1: Extend domain entities (`AiRamTier`, `AiDeviceCapability`, `AiModelPreset`, `AiAccessPolicy`, `AiRamCatalogService`)**
  - Add `AiModelFamily.qwen35` (and handle exhaustively in `AiAssistantActions.familyDisplayName` + `_IoAiEngineDataSource._toSdkModelType`).
  - Add `bool supportsWebGpu = false` to `AiDeviceCapability`; add `bool isWebBundle = false` to `AiModelPreset`.
  - Keep `AiAccessPolicy.canAccess(...)` unchanged (`!capability.isWeb`). Add `canAccessMenuImport({required String? userRole, required bool isSuperUser})` and `canUseImageAiForMenuImport(AiDeviceCapability capability)` (returns `capability.supportsWebGpu` on Web, `capability.isSupportedPlatform` on native).
  - In `AiRamCatalogService.evaluatePresets`, add optional `bool isWebPlatform = false` filtering (`presets.where((p) => p.isWebBundle == isWebPlatform)`), keeping default `false` backwards-compatible with `test/ai_assistant/ai_domain_and_catalog_test.dart`. Add `recommendedMenuImportPreset` picking the highest-compatibility installed model (or best recommended/compatible preset for `needsVision`; returning `null` when `needsVision == true` on native `AiRamTier.ram2Gb`), preferring multilingual `Gemma 4 E4B` (12–24 GB), `Gemma 4 E2B` (8 GB / WebGPU), `Qwen2-VL 2B` (6 GB), `Qwen3.5 0.8B-VL` (4 GB), and `Qwen3 0.6B` / `Qwen3.5 0.8B` (2–4 GB text).
- [ ] **Step 2: Expand `AiModelCatalogData.defaultPresets` with multilingual `Apache-2.0` presets**
  Add `qwen3.5-0.8b` (`qwen3.5-0.8b/dynamic-wi8`, 791 MB), `qwen3.5-0.8b-vl` (`qwen3.5-0.8b/vl-int8`, 1,304 MB, `supportsImage: true`), `qwen2-vl-2b` (`qwen2-vl-2b/generic`, 1,783 MB, `supportsImage: true`), and `gemma-4-e2b-it-web-gpu` (`gemma-4-e2b-it/web-gpu`, `gemma-4-E2B-it-gpu__rev-cccc664ea930.litertlm`, 2,341 MB, `supportsImage: true`, `isWebBundle: true`, `recommendedTiers: {AiRamTier.ram8Gb}`). Update `gemma-4-e2b-it`, `gemma-4-e4b-it`, and `gemma-4-26b-a4b-it-gpu` `licenseLabel` to `'Apache-2.0'`. Map all new keys in `_IoAiEngineDataSource._resolveCatalogVariant`.
- [ ] **Step 3: Implement `ai_device_capability_web.dart` and `ai_engine_datasource_web.dart` via conditional `dart.library.js_interop`**
  - `ai_device_capability_web.dart`: checks browser `navigator.gpu` via `dart:js_interop` to set `supportsWebGpu`, returning `isWeb: true`, `isSupportedPlatform: supportsWebGpu`, `supportsGpu: supportsWebGpu`, `detectedRamTier: AiRamTier.ram8Gb`.
  - `ai_engine_datasource_web.dart`: initializes `FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()], webStorageMode: WebStorageMode.streaming)`, installs `LiteRtLmModels.gemma4E2bIt.webGpu` to OPFS, lists/activates/uninstalls web installations, and implements `runStructuredExtraction` (skipping `ResponseFormat.jsonSchema` on Web since `@litert-lm/core` refuses it, collecting streamed/full response, and closing the temporary session in `finally`).
  - Wire `if (dart.library.js_interop)` in `ai_engine_datasource_factory.dart` and `ai_device_capability_datasource.dart`.
- [ ] **Step 4: Implement `runStructuredExtraction` in `_IoAiEngineDataSource`, expose `extractStructuredMenu` & register `ExtractStructuredMenuUseCase`**
  - In `_IoAiEngineDataSource.runStructuredExtraction`: load/reuse `_activeModel` with `supportImage: imageBytes != null`, open an isolated short-lived `InferenceSession` (`openSession(responseFormat: format, enableThinking: false)` wrapping `model.refusalFor(format)` safely so CPU/GPU Android/iOS/Desktop use constrained JSON when supported and fall back to prompt JSON otherwise), add `Message.withImage` or `Message.text`, return raw response string, and close the session in `finally`.
  - In `AiAssistantRepositoryImpl.getModelsSnapshot`, fetch `engineDataSource.listInstalledModels()` when `cap.isSupportedPlatform` (including WebGPU browsers, passing `isWebPlatform: cap.isWeb` into `evaluatePresets`).
  - In `AiAssistantRepositoryImpl.extractStructuredMenu`, enforce policy consent check, select active model (preferring vision model when `requireVision`), resize incoming image bytes to max `1600px` if needed, and delegate to `engineDataSource.runStructuredExtraction`.
  - Add `ExtractStructuredMenuUseCase` to `ai_assistant_usecases.dart` and register it in `ai_assistant_injection.dart`.
- [ ] **Step 5: Verify static analysis & existing AI unit tests**
  Run: `dart analyze && flutter test test/ai_assistant/ai_domain_and_catalog_test.dart`
  Expected: `No issues found!` and `All tests passed!`.

---

### Task 4: PDF Inspection (`pdfrx` + `Syncfusion`), Spatial Parser & Multi-Page JSON Parser

**Files:**
- Create: `lib/packages/menu_item/domain/entities/menu_import_models.dart`
- Create: `lib/packages/menu_item/domain/services/menu_pdf_inspector.dart`
- Create: `lib/packages/menu_item/domain/services/syncfusion_spatial_menu_parser.dart`
- Create: `lib/packages/menu_item/domain/services/menu_ai_json_parser.dart`

**Interfaces:**
- Consumes: `syncfusion_flutter_pdf`, `package:pdfrx/pdfrx.dart as pdfrx`, existing `MenuItem` DB `foodType` constants.
- Produces:
  - `enum PdfExtractionMode { imagesAndOcr, textOnly }`
  - `enum PdfPageContentType { textOnly, imageOrScanned, hybrid }`
  - `class MenuPdfInspection`, `class MenuPdfPageInspection`, `class SpatialTextLine`
  - `class MenuExtractionCarryOverContext` (`pageNumber`, `detectedFooterText`, `activeCategoryName`, `activeSubcategoryName`, `activeFoodType`, `pageTitleOrCoverCue`)
  - `class ExtractedVariationDraft`, `class ExtractedMenuItemDraft`, `class ExtractedMenuDraft` (`items`, `warnings`, `usedEngineLabel`, `requiresAiTranslation`)
  - `MenuPdfInspector.inspect(Uint8List pdfBytes) -> Future<MenuPdfInspection>`
  - `MenuPdfInspector.renderPagePng(Uint8List pdfBytes, int pageIndex, {int maxDimension = 1600}) -> Future<Uint8List>`
  - `MenuPdfInspector.extractAllSpatialTextLines(Uint8List pdfBytes) -> Future<List<List<SpatialTextLine>>>`
  - `SyncfusionSpatialMenuParser.parsePages(List<List<SpatialTextLine>> pagesLines) -> ({ExtractedMenuDraft draft, bool hasNonEnglishCharacters})`
  - `MenuAiJsonParser.menuExtractionJsonSchema() -> Map<String, dynamic>`
  - `MenuAiJsonParser.buildPagePrompt({required int pageIndex, required int totalPages, required String targetLanguage, required MenuExtractionCarryOverContext carryOver, String? spatialTextSummary}) -> String`
  - `MenuAiJsonParser.parsePageResponse({required String rawOutput, required int pageNumber, required String targetLanguage, required MenuExtractionCarryOverContext previousContext}) -> ({List<ExtractedMenuItemDraft> items, MenuExtractionCarryOverContext nextContext, List<String> warnings})`

- [ ] **Step 1: Define immutable import domain models in `menu_import_models.dart`**
  Include `PdfExtractionMode` (`imagesAndOcr`, `textOnly`), `PdfPageContentType` (`textOnly`, `imageOrScanned`, `hybrid`), `MenuPdfPageInspection`, `MenuPdfInspection`, `SpatialTextLine`, `MenuExtractionCarryOverContext` (`pageNumber`, `detectedFooterText`, `activeCategoryName`, `activeSubcategoryName`, `activeFoodType`, `pageTitleOrCoverCue`), `ExtractedVariationDraft`, `ExtractedMenuItemDraft`, and `ExtractedMenuDraft` (`items`, `warnings`, `usedEngineLabel`, `requiresAiTranslation`) with `Equatable` + `copyWith` helpers.
- [ ] **Step 2: Implement `MenuPdfInspector` using `syncfusion_flutter_pdf` + `pdfrx` (`as pdfrx`)**
  - `inspect`: opens Syncfusion `PdfDocument(inputBytes: pdfBytes)` to count `nonWhitespaceChars` per page (`hasReadableText = chars >= 25`) and `pdfrx.PdfDocument.openData(pdfBytes)` to inspect `page.loadImages()` per page (ignoring specks where `width <= 12 && height <= 12`). Classifies each page (`textOnly`, `imageOrScanned`, `hybrid`) and sets `recommendedMode = hasAnyImagesOrScanned ? PdfExtractionMode.imagesAndOcr : PdfExtractionMode.textOnly`. Always disposes Syncfusion & `pdfrx` documents in `finally`.
  - `extractAllSpatialTextLines`: opens `PdfDocument(inputBytes: pdfBytes)` once to extract `List<List<SpatialTextLine>>` across all pages, disposing cleanly in `finally`.
  - `renderPagePng`: renders a single `pdfrx` page capped at `maxDimension` (`1600px`) max edge via `page.render(...) -> pdfImage.createImage() -> uiImage.toByteData(format: ui.ImageByteFormat.png)`, disposing `uiImage`, `pdfImage`, and `document` in nested `try/finally` blocks.
- [ ] **Step 3: Implement `SyncfusionSpatialMenuParser` for fast deterministic Text-Only PDFs**
  - Clusters `SpatialTextLine`s into top header (`<10%` page height), bottom footer (`>88%` page height, capturing page numbers + `"Veg"`/`"Non-Veg"` banner hints), and body rows/columns (clustering `top` within `0.6 * fontSize` and splitting columns by horizontal x-gaps).
  - Detects bold or larger-than-median font lines without trailing prices as `Category` / `Subcategory` headers, matches trailing numbers/prices to items & variations, flags `hasNonEnglishCharacters` (and sets `draft.requiresAiTranslation = hasNonEnglishCharacters`) when non-ASCII scripts or diacritics/non-English menu cues appear, enforces `costPrice = double.parse((sellingPrice * 0.70).toStringAsFixed(2))`, `durationMinutes = 5`, `description = null`, and propagates header/footer `Veg`/`Non-Veg` context across pages.
- [ ] **Step 4: Implement `MenuAiJsonParser` (Schema, Multi-Page Prompt & Resilient Repair)**
  - Prompt instructs the model to: analyze top-of-column/row headers as `categoryName` & `subcategoryName`, infer Indian green/red/egg dot icons + page/footer dietary cues (`Vegetarian`, `Non-Vegetarian`, `Ovo-Vegetarian`, `Vegan`), translate all strings from any worldwide language into `targetLanguage`, omit absent `description` (`null`), extract numeric `sellingPrice` per item or variation, and carry forward `previousContext` (`activeCategoryName`, `activeSubcategoryName`, `activeFoodType`, `detectedFooterText`).
  - `parsePageResponse` strips `<thought>` blocks / markdown fences, repairs common trailing-comma JSON issues, clamps negative prices and rejects missing/zero `sellingPrice`, enforces `costPrice = double.parse((sellingPrice * 0.70).toStringAsFixed(2))`, defaults `durationMinutes = 5`, normalizes `foodType` to `AddEditMenuItemScreen`'s exact DB values (`Vegetarian`, `Non-Vegetarian`, `Ovo-Vegetarian`, `Vegan`, etc.), and returns updated `MenuExtractionCarryOverContext`.
- [ ] **Step 5: Run `dart analyze lib/packages/menu_item`**
  Expected: `No issues found!`.

---

### Task 5: Persistence Usecase (`SaveExtractedMenuUseCase`) & `MenuImportCubit`

**Files:**
- Create: `lib/packages/menu_item/domain/usecases/save_extracted_menu_usecase.dart`
- Create: `lib/packages/menu_item/presentation/bloc/menu_import_cubit.dart`
- Create: `lib/packages/menu_item/presentation/bloc/menu_import_state.dart`
- Modify: `lib/packages/menu_item/menu_item_injection.dart`

**Interfaces:**
- Consumes: Task 2 (`PickedMenuSource`), Task 3 (`DetectAiDeviceCapabilityUseCase`, `GetAiModelsUseCase`, `ManageAiPolicyConsentUseCase`, `DownloadAiModelUseCase`, `SelectAiModelUseCase`, `ExtractStructuredMenuUseCase`, `AiAccessPolicy`, `AiRamCatalogService`), Task 4 (`MenuPdfInspector`, `SyncfusionSpatialMenuParser`, `MenuAiJsonParser`, import domain models), and existing `GetMenuCategoriesUseCase`, `AddMenuCategoryUseCase`, `GetMenuSubcategoriesUseCase`, `AddMenuSubcategoryUseCase`, `AddMenuItemUseCase`.
- Produces:
  - `SaveExtractedMenuUseCase.call(List<ExtractedMenuItemDraft> selectedItems) -> Future<Either<Failure, ({int createdCategories, int createdSubcategories, int createdItems})>>`
  - `MenuImportCubit` states (`sealed class MenuImportState`): `MenuImportIdle`, `MenuImportInspectingPdf`, `MenuImportAwaitingPdfMode`, `MenuImportAwaitingModelConsent`, `MenuImportUnsupportedRequirement`, `MenuImportDownloadingModel`, `MenuImportExtracting`, `MenuImportReviewReady` (with `existingCategoryNamesLower` & `existingSubcategoryCompositeKeysLower`), `MenuImportSaving`, `MenuImportSaved`, `MenuImportFailure`.

- [ ] **Step 1: Implement `SaveExtractedMenuUseCase`**
  - Fetches existing categories (`GetMenuCategoriesUseCase`) and subcategories (`GetMenuSubcategoriesUseCase`).
  - Builds case-insensitive trimmed lookup maps (`name.trim().toLowerCase() -> id`, `'$catId::${subName.trim().toLowerCase()}' -> id`).
  - For each included item: creates missing `MenuCategory` via `AddMenuCategoryUseCase` (defaulting uncategorized items to `'General'`) and missing `MenuSubcategory` (when `subcategoryName` is non-empty) via `AddMenuSubcategoryUseCase`, caching newly created IDs in the lookup map to prevent duplicates within the batch.
  - Builds `MenuItem` (`hashId: Uuid().v4()`, `duration: item.durationMinutes`, `durationSeconds: null`, `description: trimmed.isEmpty ? null : trimmed`, `isTodayAvailable: true`, `isSimpleVariation: item.isSimpleVariation`, `purchaseUnit: 'Unit'`, `quantity: '1'`, `costPrice`/`sellingPrice` from first/single variation, and full `variations` list with `0.70x` cost prices) and saves via `AddMenuItemUseCase`.
- [ ] **Step 2: Implement `MenuImportCubit` + `MenuImportState` using `part` / `part of` and `sealed class`**
  - Constructor injects `MenuPdfInspector`, `SyncfusionSpatialMenuParser`, `MenuAiJsonParser`, `DetectAiDeviceCapabilityUseCase`, `GetAiModelsUseCase`, `ManageAiPolicyConsentUseCase`, `DownloadAiModelUseCase`, `SelectAiModelUseCase`, `ExtractStructuredMenuUseCase`, `GetMenuCategoriesUseCase`, `GetMenuSubcategoriesUseCase`, and `SaveExtractedMenuUseCase`.
  - Manages the full state machine: `startFromPickedSource(PickedMenuSource, {String targetLanguage = 'English'})` $\rightarrow$ PDF inspection $\rightarrow$ `selectPdfMode(PdfExtractionMode)` $\rightarrow$ checks installed models, `AiPolicyConsentStatus`, and storage headroom:
    - If deterministic `textOnly` PDF with `targetLanguage == 'English'` and `hasNonEnglishCharacters == false` succeeds cleanly, skip model download completely and go straight to `MenuImportReviewReady`!
    - If AI/Vision or background translation (`hasNonEnglishCharacters == true` or `targetLanguage != 'English'`) is needed:
      - Check `AiAccessPolicy.canUseImageAiForMenuImport(capability)` and `AiRamCatalogService.recommendedMenuImportPreset(..., needsVision: needsVision)`. If Web lacks WebGPU for vision, native phone is `2 GB RAM` for vision, or storage headroom is insufficient, emit `MenuImportUnsupportedRequirement` (preserving a Text-Only PDF option when inspecting a PDF).
      - If no suitable model is installed yet (first time only): emit `MenuImportAwaitingModelConsent(preset, capability, consentStatus, needsVision)`.
      - `confirmAndDownloadModel(AiModelPreset preset, {AiModelDownloadNotificationLabels? notificationLabels})` calls `ManageAiPolicyConsentUseCase.accept()`, listens to `DownloadAiModelUseCase(preset, notificationLabels: notificationLabels)`, emits `MenuImportDownloadingModel` with active `.litertlm` filename + `%`, and on completion proceeds directly into `MenuImportExtracting` (`page 1 .. N` with carry-over context + `ExtractStructuredMenuUseCase` + `MenuAiJsonParser`).
  - Fetches existing categories/subcategories to populate `existingCategoryNamesLower` and `existingSubcategoryCompositeKeysLower` on `MenuImportReviewReady` so `[New]` UI badges remain live.
  - Supports `updateTargetLanguage(String)`, inline draft edits (`toggleItem`, `updateItem`, `removeItem`, `applyDefaultDuration`, `recalculateCostPrices`), `cancelExtractionOrDownload()`, and `saveDraft()` (running `SaveExtractedMenuUseCase`).
  - Properly cancels active stream subscriptions in `close()`.
- [ ] **Step 3: Register `MenuPdfInspector`, `SyncfusionSpatialMenuParser`, `MenuAiJsonParser`, `SaveExtractedMenuUseCase`, and `MenuImportCubit` in `menu_item_injection.dart`**
- [ ] **Step 4: Run `dart analyze lib/packages/menu_item`**
  Expected: `No issues found!`.

---

### Task 6: UI Implementation — Dialogs, Live Download Progress, Draft Review Screen & Menu Items Entry

**Files:**
- Modify (if needed): `lib/packages/ai_assistant/presentation/pages/ai_assistant/widget/ai_policy_consent_view.dart` (add optional `bool isReadOnlyModal = false` so the consent modal hides its accept CTA when previewed inside the download dialog)
- Create: `lib/packages/menu_item/presentation/pages/menu_item_import/widget/menu_import_empty_view.dart`
- Create: `lib/packages/menu_item/presentation/pages/menu_item_import/widget/menu_import_pdf_mode_dialog.dart`
- Create: `lib/packages/menu_item/presentation/pages/menu_item_import/widget/menu_import_model_download_dialog.dart`
- Create: `lib/packages/menu_item/presentation/pages/menu_item_import/widget/menu_import_download_progress_view.dart`
- Create: `lib/packages/menu_item/presentation/pages/menu_item_import/widget/menu_import_category_badge_bar.dart`
- Create: `lib/packages/menu_item/presentation/pages/menu_item_import/widget/menu_import_item_card.dart`
- Create: `lib/packages/menu_item/presentation/pages/menu_item_import/menu_item_import_review_actions.dart`
- Create: `lib/packages/menu_item/presentation/pages/menu_item_import/menu_item_import_review_screen.dart`
- Modify: `lib/packages/menu_item/presentation/pages/menu_item_list/menu_item_list_screen.dart`
- Modify: `lib/packages/menu_item/presentation/pages/menu_item_list/menu_item_list_screen_actions.dart`
- Modify: `lib/packages/menu_item/presentation/navigation/menu_item_routes.dart`
- Modify: `lib/packages/core/navigation/app_routes.dart`
- Modify: `lib/packages/core/navigation/app_router.dart`

**Interfaces:**
- Consumes: Task 1 (`LocaleKeys`), Task 2 (`showMenuSourcePickerSheet`, `PickedMenuSource`), Task 3 (`AiAccessPolicy.canAccessMenuImport`), Task 5 (`MenuImportCubit`, `MenuImportState`), `AiPolicyConsentView`, `TranslatorLanguageModel`, `MenuCategoryFullListCubit`, `MenuSubcategoryBloc`, `MenuItemBloc`.
- Produces:
  - `AppRoutePath.importMenuItemScreenRoute = 'menu-item-import'` & `AppRouteName.menuItemImport = 'menu-item-import'` (`getTitleForRouteName` -> `'AI Menu Import'`)
  - Full mobile/tablet/desktop/web UI wired to `MenuImportCubit` and refreshing `MenuCategoryFullListCubit`, `MenuSubcategoryBloc`, and `MenuItemBloc` upon save.

- [ ] **Step 1: Build modular widgets (`menu_import_empty_view.dart`, `menu_import_pdf_mode_dialog.dart`, `menu_import_model_download_dialog.dart`, `menu_import_download_progress_view.dart`, `menu_import_category_badge_bar.dart`, `menu_import_item_card.dart`)**
  - `menu_import_pdf_mode_dialog.dart`: Mode 2 `AlertDialog` / `showResponsiveModal` displaying detected page count, meaningful image count, and both cards (*"PDF containing images / scanned pages"* vs *"Only text contents inside the PDF"*) with the detected choice pre-selected + **"Recommended"** badge + inline warning if overriding an image PDF to text-only.
  - `menu_import_model_download_dialog.dart`: First-time-only `AlertDialog` showing detected RAM tier, exact `.litertlm` filename & size, storage/RAM headroom status, 100% local privacy assurance, and `AiPolicyConsent` acknowledgment checkbox + *"View full policy"* button (opening `AiPolicyConsentView` in read-only modal mode inside `shared.showResponsiveModal`).
  - `menu_import_download_progress_view.dart`: Displays active downloading `.litertlm` filename(s), live percentage (`FontFeature.tabularFigures()`), downloaded vs. total MB/GB status, `LinearProgressIndicator`, first-time-only reassuring copy, and Cancel button.
  - `menu_import_category_badge_bar.dart` & `menu_import_item_card.dart`: Dual-themed responsive UI (`Theme.of(context).colorScheme` & `textTheme`, `.inExpandedRow()` on dish titles, `Wrap` for `[New]` / `Veg/Non-Veg` / `5 min` badges), editable name, optional description, category/subcategory inputs, selling price + live `0.70x` cost price, `5 min` cooking time chip/picker, and variation rows; `MenuImportItemCard` owns dedicated `TextEditingController`s + `FocusNode`s properly `.clear()`ed and `.dispose()`d in `dispose()`.
- [ ] **Step 2: Build `MenuItemImportReviewScreen` (`OrientationBuilder` + `shared.ResponsiveLayout`) & `MenuItemImportReviewActions`**
  - Handles all `MenuImportState` states cleanly (`shared.LoadingPage`, `MenuImportDownloadProgressView`, extracting progress per page `X of Y`, `MenuImportUnsupportedRequirement` with Text-Only PDF fallback CTA when viewing a PDF, `MenuImportEmptyView` when zero items or `initialSource == null` on Web browser refresh, `shared.ErrorPage`, and editable draft list wrapped in `PrimaryScrollController` + `Scrollbar` + `MediaQuery.viewPaddingOf(context).bottom` padding + `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag`).
  - Calls `FocusManager.instance.primaryFocus?.unfocus()` before opening dialogs/modals, includes Target Output Language dropdown in the toolbar (defaulting to `'English'`, listing worldwide languages from `TranslatorLanguageModel`), shows `[New]` category/subcategory summary, and **Save Selected** action refreshes `MenuCategoryFullListCubit`, `MenuSubcategoryBloc`, and `MenuItemBloc`.
- [ ] **Step 3: Wire `MenuItemListScreen` entry button, `MenuItemRoutes`, `AppRoutePath`/`AppRouteName`, and `AppRouter.evaluateRedirect`**
  - Check `AiAccessPolicy.canAccessMenuImport` (reusing `HomeScreenDrawer`'s privileged-role session check) before rendering the `Icons.document_scanner_outlined` AI Import `IconButton` in `MenuItemListScreen`'s `AppBar` and guard `menuItemImport` inside `AppRouter.evaluateRedirect`.
  - Tapping AI Import opens `showMenuSourcePickerSheet(context)`, then pushes `menuItemImport` route passing `PickedMenuSource` in `extra`.
- [ ] **Step 4: Run `dart analyze` and existing unit tests**
  Run: `dart analyze && flutter test test/ai_assistant/`
  Expected: `No issues found!` and all existing tests pass.

---

### Task 7: Verification & Gated Business-Logic Unit Tests (Post-UI User Confirmation Only)

**Files (only created if user explicitly confirms):**
- Create: `test/menu_item/menu_pdf_inspector_test.dart`
- Create: `test/menu_item/syncfusion_spatial_menu_parser_test.dart`
- Create: `test/menu_item/menu_ai_json_parser_test.dart`
- Create: `test/menu_item/save_extracted_menu_usecase_test.dart`
- Create: `test/menu_item/menu_import_cubit_test.dart`
- Update: `test/ai_assistant/ai_domain_and_catalog_test.dart`

**Interfaces:**
- Consumes: Task 3 (`AiAccessPolicy`, `AiRamCatalogService`, `AiModelCatalogData`), Task 4 (`MenuPdfInspector`, `SyncfusionSpatialMenuParser`, `MenuAiJsonParser`), Task 5 (`SaveExtractedMenuUseCase`, `MenuImportCubit`, `MenuImportState`).
- Produces: Pure business-logic unit tests (`flutter test`, zero widget/integration tests per `.agents/AGENTS.md` §6).

- [ ] **Step 1: Verify static analysis after Task 6**
  Run: `dart analyze` $\rightarrow$ Expected: `No issues found!`.
- [ ] **Step 2: Ask user the mandatory testing question (`.agents/AGENTS.md` §6)**
  Ask: *"Do you want to implement unit test cases for the business logic?"*
  - If user declines: stop cleanly—do not write tests.
  - If user confirms: execute Steps 3–5 below.
- [ ] **Step 3: Write failing unit tests covering all 5 Review Focus cases + large datasets**
  - `menu_pdf_inspector_test.dart`: assert programmatic PDF -> `PdfExtractionMode.textOnly`, raster/scanned PDF -> `PdfExtractionMode.imagesAndOcr`, hybrid PDF (text + image `>=12px`) -> `PdfPageContentType.hybrid` + `imagesAndOcr`, and `<12px` decorative bullets -> `textOnly`.
  - `syncfusion_spatial_menu_parser_test.dart`: assert multi-column row/column grouping, top header -> `categoryName`/`subcategoryName`, footer `"Veg Menu"` carryover, `costPrice == (sellingPrice * 0.70)`, `durationMinutes == 5`, `description == null`, and `hasNonEnglishCharacters == true` for non-ASCII menus.
  - `menu_ai_json_parser_test.dart`: assert `<thought>` & markdown fence stripping, trailing-comma repair, negative/zero price handling, `foodType` normalization, and Front `"Non-Veg Menu"` -> Back `"Veg Menu"` carry-over switch in `MenuExtractionCarryOverContext`.
  - `save_extracted_menu_usecase_test.dart`: assert case-insensitive trimmed dedup (`"HOT COFFEES"` matches `"Hot Coffees"`), parent-before-child inserts, `0.70x` variation cost prices, and `1,000+` dish batch performance.
  - `menu_import_cubit_test.dart`: assert first-time consent & live download progress transitions, `cancelExtractionOrDownload()` clean reset, skip-download when model installed, and `2 GB` / non-WebGPU `MenuImportUnsupportedRequirement` transitions.
  - `ai_domain_and_catalog_test.dart`: assert `canAccessMenuImport` on Web + `Apache-2.0` presets uniqueness & RAM recommendations.
- [ ] **Step 4: Run `flutter test test/menu_item/ test/ai_assistant/`**
  Expected: All unit tests PASS with exit code `0`.
- [ ] **Step 5: Run final `dart analyze`**
  Expected: `No issues found!`.
