# AI Menu Item Import & Background English Translation — Design Spec

**Date:** 2027-01-02  
**Status:** Ready for Final User Approval (Builder Check Completed)  
**Scope:** Mobile (Android/iOS) + Web (`kIsWeb`), Clean Architecture across `shared`, `ai_assistant`, `menu_item`, `menu_category`, and `menu_subcategory`

---

## 1. Intent & Why
Cafe owners and managers frequently receive supplier, designer, or printed menus in images or PDFs across many languages worldwide. Manually re-typing dozens of categories, subcategories, dishes, sizes/variations, prices, and Veg/Non-Veg indicators into Coozy The Cafe is slow and error-prone.

This feature adds a one-click **AI Menu Import** flow directly from the Menu Items screen (`MenuItemListScreen`) that:
- Accepts menu photos (captured via the device's **native system Camera app** or picked via **File Picker** on mobile, or **Drag & Drop + File Picker** on Web) and **multi-page PDFs**.
- Runs **100% free, open-source, strictly on-device** PDF inspection, OCR/Vision recognition, spatial layout grouping, and background translation to **English**—zero cloud uploads, zero third-party AI/OCR/translation APIs, and zero paid tiers.
- Automatically generates exact `MenuCategory`, `MenuSubcategory`, `MenuItem`, and `MenuItemVariation` records (with editable draft review before saving).

---

## 2. Goals, Non-Goals & Anti-Goals

### Goals
1. **Strict Local Privacy**: Zero network upload of menu photos, PDFs, or extracted text. Inference, PDF parsing, OCR/vision, and English translation execute strictly on-device (or in browser WebGPU/OPFS on Web).
2. **One-Click Entry Point on Menu Items Screen**: Add a clear AI import action button on `MenuItemListScreen` (`lib/packages/menu_item/presentation/pages/menu_item_list/menu_item_list_screen.dart`).
3. **Platform-Specific Source Picker (`shared`)**:
   - **Mobile (`!kIsWeb`)**: Show **only two choices** in a responsive bottom sheet (`shared.showResponsiveModal`):
     1. **Camera** — Launches the phone's **native system Camera app** via `image_picker` (`ImageSource.camera`, *not* the in-app `camera` package) to preserve hardware auto-focus, HDR, and sharp small-font menu text, with guidance to shoot crisp photos (and optional "Add another page" sequential capture for Front/Back menu cards).
     2. **File Picker** — Opens the device file manager/gallery via `file_picker` (`FilePicker.pickFiles(allowMultiple: true, ...)`), supporting single/multiple sequential images (`png`, `jpg`, `jpeg`, `webp`) or a `.pdf` file.
     - **No drag-and-drop `DropTarget` on mobile.**
   - **Web (`kIsWeb`)**: Show a responsive modal with a **`DropTarget` (`desktop_drop`)** drag-and-drop zone plus **File Picker** (multi-image or `.pdf`), with no camera option.
4. **First-Time-Only Model Download Confirmation (`AlertDialog`), Policy Consent & Live File Progress**:
   - **Only on first use** (when no suitable local AI model is installed on the device yet):
     - Show an `AlertDialog` informing the user that the local AI assistant model files need to be downloaded **once** for offline/private use, explicitly showing the **model file name(s)** (e.g., `gemma-4-E2B-it.litertlm`), file size (MB/GB), device RAM tier fit, storage headroom check, 100% local privacy confirmation, and a concise `AiPolicyConsent` + open-source model license acknowledgment checkbox/notice (with a *"View full policy"* modal link reusing `AiPolicyConsentView`).
     - Tapping **Accept & Download** records `acceptPolicyConsent()` in `AiAssistantRepository` (eliminating any detour to `AiAssistantPage`) and immediately starts downloading while displaying a **live download progress view** showing the active downloading file name(s), progress percentage (`0–100%`), downloaded vs. total MB/GB status, progress bar, and Cancel action (backed by `AiAssistantRepository.downloadProgressStream` and OS background notifications) before automatically continuing into menu extraction.
   - **On subsequent imports** (once a compatible local model is already installed and policy is accepted): skip the download dialog and download progress view completely and begin extraction immediately.
5. **Mode 2 Auto-Detected PDF Dialog**: On selecting a PDF, pre-scan every page using `syncfusion_flutter_pdf` (`PdfTextExtractor.extractTextLines`) + `pdfrx: ^3.10.0` (`page.loadImages()`, imported `as pdfrx`) and display a 2-option PDF mode dialog (*"PDF containing images / scanned pages"* vs *"Only text contents inside the PDF"*) with the auto-detected option pre-selected as **Recommended**.
6. **Multi-Tier Open-Source Multilingual Models (`Apache-2.0`)**:
   - Expand `AiModelCatalogData` + `_resolveCatalogVariant` with strictly **multilingual Apache-2.0** models from `flutter_edge_ai_litertlm` (avoiding English-centric small VLMs like `SmolVLM2 500M` / `LLaVA-OneVision 0.5B` for worldwide menu translation):
     - **2 GB RAM (Text PDFs)**: `Qwen3 0.6B (Dynamic INT4)` (345 MB, multilingual text/translation). On 2 GB phones, non-English camera/photo scanning displays an inline RAM notice explaining that image OCR requires 4 GB+ RAM.
     - **4 GB RAM**: `Qwen3.5 0.8B` (`dynamicWi8`, 791 MB, multilingual text) + `Qwen3.5 0.8B-VL` (`vlInt8`, 1,304 MB, multilingual vision).
     - **6 GB RAM**: `Qwen2-VL 2B` (1,783 MB, multilingual vision) + `Qwen 2.5 1.5B Instruct (Q8)` (1,598 MB, multilingual text).
     - **8 GB RAM**: `Gemma 4 E2B IT` (2,588 MB, all-in-one vision + tools + worldwide translation).
     - **12–24 GB RAM**: `Gemma 4 E4B IT` (3,660 MB, highest-accuracy vision + tools + worldwide translation).
   - Support Web opt-in on-device WebGPU via `LiteRtLmModels.gemma4E2bIt.webGpu` (`2.34 GB`, `WebStorageMode.streaming`) plus an instant zero-download deterministic Text-PDF parser fallback for all browsers.
7. **Layout-Aware Extraction, Veg/Non-Veg & Multi-Page Continuity, Worldwide Selectable Target Translation**:
   - Group rows/columns under top-of-block headers into `Category` and `Subcategory`.
   - Translate non-English menu text from **any worldwide language** in the background, defaulting target language to **English** while offering an optional **Target Output Language** selector in the import sheet (reusing the worldwide languages in `TranslatorLanguageModel` / `LocaleCubit`).
   - Detect Indian green/red/egg dot icons *and* carry page-level dietary declarations (`"Non-Veg Menu"` front page / `"Veg Menu"` back page, `"Pure Veg"`, footer page numbers) sequentially across uploaded images and PDF pages.
8. **Role Access Control**:
   - Gate AI Menu Import on `MenuItemListScreen`, `MenuItemRoutes`, and `AppRouter.evaluateRedirect` to privileged roles (`Owner`, `Manager`, `Admin`, `SuperUser` via `AiAccessPolicy.isPrivilegedRole` / `DbConstants.permAiUse` + `permMenuWrite`), matching `AiAssistantPage` so standard staff devices cannot initiate multi-GB downloads or bulk catalog writes.
8. **Exact Menu Record Business Rules**:
   - `costPrice = sellingPrice * 0.70` (30% less than selling price, rounded to 2 decimal places).
   - Default cooking time: `duration = 5` minutes (`durationSeconds = null`).
   - `description`: optional (`null` when absent).
   - Default variation fields: `purchaseUnit = 'Unit'`, `quantity = '1'`, `isTodayAvailable = true`; named variations (e.g. Small/Medium/Large) set `isSimpleVariation = false` and apply `0.70x` cost price per variation.
   - Auto-create missing `MenuCategory` and `MenuSubcategory` records (case-insensitive deduplication) before saving `MenuItem` records.
9. **Editable Draft Review Sheet**: Present extracted categories (`[New]` vs matched), subcategories, items, variations, Veg/Non-Veg food type, selling/cost prices, `5 min` duration, and nullable description for quick review before batch-saving to Drift.

### Non-Goals
- No cloud APIs, Firebase/Gemini API keys, proprietary Google ML Kit (`google_mlkit_text_recognition`), or unofficial `translator` scraping.
- No in-app `camera` package preview UI.
- No breaking the read-only chat boundary inside `AiAssistantPage` (`AiCafeToolRegistry` remains read-only for conversational chat).
- No automated widget/integration tests; unit tests for business logic only after implementation and explicit user confirmation (`.agents/AGENTS.md` §6).

### Anti-Goals
- Never leak or transmit images/PDFs off-device.
- Never load a model that exceeds safe RAM headroom (e.g., never default `Gemma 4 E2B` on 2–6 GB mobile devices).
- Never drop localized strings or violate Light/Dark theming, responsive layout rules (`OrientationBuilder` + `shared.ResponsiveLayout` + `shared.showResponsiveModal`), or controller lifecycle disposal rules.

---

## 3. Constraints
1. **Flutter/Dart SDK**: Workspace runs Flutter `3.50.4` / Dart `3.14.4`, satisfying `pdfrx: ^3.10.0` (MIT). Alias `pdfrx` (`import 'package:pdfrx/pdfrx.dart' as pdfrx;`) to avoid `PdfDocument` symbol collision with `syncfusion_flutter_pdf`.
2. **Existing `AiAccessPolicy` & Web Scope Boundary**: Currently `AiAccessPolicy.canAccess`, `AppRouter.evaluateRedirect`, `HomeScreenDrawer._resolveAiAssistantVisibility`, `ai_device_capability_stub.dart`, and `ai_engine_datasource_stub.dart` block `kIsWeb` for `AiAssistantPage` chat. We **keep `AiAssistantPage` chat mobile/desktop-only** (`AiAccessPolicy.canAccess` unchanged for chat, preserving `HomeScreenDrawer` and existing chat router tests) and add a dedicated `AiAccessPolicy.canAccessMenuImport` check unlocking Web (`DropTarget`, instant Text-PDF parsing, and opt-in `Gemma 4 E2B webGpu`) strictly for **AI Menu Import** for privileged roles (`Owner`, `Manager`, `Admin`, `SuperUser`).
3. **Package Compatibility (`desktop_drop: ^0.8.4` / `cross_file: ^0.3.x`)**: `share_plus` (`^13.3.1`), `image_picker` (`^1.2.4` / `image_picker_for_web`), and `file_picker` (`^13.6.2`) depend on `cross_file ^0.3.x` (for example `share_plus_web.dart` reads `file.name` as `String` and `file.mimeType`, and `image_picker_for_web` instantiates `XFile(...)`), so forcing `desktop_drop: ^0.9.2` + `cross_file: ^0.4.1` breaks both app code and plugin builds. Keeping `desktop_drop: ^0.8.4` (`cross_file 0.3.5+5`) keeps `dart analyze` clean across all existing callers and new Web `DropTarget` code, alongside `flutter_edge_ai: ^2.9.7` and `flutter_edge_ai_litertlm: ^1.26.0`.
4. **Web CSP & Storage Limit (`web/index.html`)**:
   - Browser `cacheApi` fails past 2 GiB; Web `Gemma 4 E2B webGpu` (`2.34 GB`) requires `WebStorageMode.streaming` (OPFS) plus `web/cache_api.js`, `web/opfs_helper.js`, `@litert-lm/core@0.21.0`, and updating `web/index.html`'s `Content-Security-Policy` `script-src` to permit `@litert-lm/core` (CDN `https://cdn.jsdelivr.net` or self-hosted in `web/`).
   - `ResponseFormat.jsonSchema` is refused on Web (and on NPU/thinking budgets); extraction must fall back to prompt-enforced JSON + resilient JSON repair parsing.
5. **MenuItem Persistence Integrity**: Creating categories, subcategories, and menu items must go through existing domain repositories/usecases (`AddMenuCategoryUseCase`, `AddMenuSubcategoryUseCase`, `AddMenuItemUseCase`) so `hashId` generation and `SyncDispatcher` offline-sync queue payloads stay intact.
6. **Sequential Memory Safety**: Only one PDF page image or menu photo (~1600px max dimension) is encoded/inferred at a time; `ui.Image` and `pdfrx.PdfImage` handles must be disposed immediately per page.

---

## 4. Approaches Considered & Selected

### Mobile & OCR Architecture
| Option | Summary | Trade-off | Decision |
|---|---|---|---|
| **Approach 1 (Selected)** | **Apache-2.0 Multilingual Vision Models (`flutter_edge_ai_litertlm`) + `pdfrx` (`^3.10.0`) + `syncfusion_flutter_pdf`** | Zero extra OCR binaries, reads worldwide scripts without `.traineddata` packs, directly detects green/red Veg/Non-Veg dots & table layouts; non-English image scanning requires >=4 GB RAM (`Qwen3.5 0.8B-VL` / `Qwen2-VL 2B` / `Gemma 4`), while 2 GB phones support multilingual text PDFs (`Qwen3 0.6B`) | **Selected** |
| Approach 2 | `tesseract_ocr` (BSD-3) + Apache-2.0 text LLM | Stronger raw text on 2–4 GB devices without VLM, but requires bundling/downloading `.traineddata` per language and misses green/red dot icons without custom image heuristics | Rejected |
| Approach 3 | Conversational write tools inside `AiAssistantPage` | Reuses chat UI, but hits 1-image/turn & output-token caps and breaks read-only chat safety | Rejected |

### PDF Inspection & Extraction Mode
- **Mode 2 (Selected)**: Auto-inspect every PDF page with `syncfusion_flutter_pdf` (`extractTextLines`) + `pdfrx` (`loadImages()`), then present the 2-option PDF Mode Dialog (*"PDF containing images / scanned pages"* vs *"Only text contents inside the PDF"*) with the detected mode pre-selected and labeled **Recommended**. Zero guesswork, full transparency.

### Web Support
| Option | Summary | Trade-off | Decision |
|---|---|---|---|
| **Web Option 1 (Selected)** | **Opt-in WebGPU (`Gemma 4 E2B webGpu`, 2.34 GB OPFS) + Instant Zero-Download Text-PDF Fallback** | Full Drag-and-Drop + Mode 2 PDF + browser-local Vision OCR on WebGPU browsers (Chrome/Edge), while Text-only PDFs work instantaneously on *all* browsers with 0 MB download | **Selected** |
| Web Option 2 | Drag-and-Drop + Text-Only PDFs on Web; no WebGPU image AI | Smaller web footprint, but denies browser users image/scanned-PDF menu scanning | Rejected |

---

## 5. Detailed Design

### 5.1 Package & File Organization (Clean Architecture)
1. **`lib/packages/shared/`**
   - `widgets/menu_source_picker/menu_source_picker_sheet.dart`: Reusable responsive picker using `shared.showResponsiveModal`.
     - Mobile (`!kIsWeb`): Two clean cards/tiles—**Camera** (`ImagePicker` `ImageSource.camera`, with crisp auto-focus hint + optional sequential capture loop) and **File Picker** (`FilePicker.pickFiles` multi-image or single `.pdf`). No `DropTarget`.
     - Web (`kIsWeb`): **`DropTarget`** (`desktop_drop`) drag-and-drop card + **File Picker** button (multi-image or single `.pdf`).
     - Returns a typed `PickedMenuSource` (`images: List<MenuImageSourceFile>` or `pdf: MenuPdfSourceFile`), using `Uint8List` + file names so Mobile & Web share one contract without `dart:io` `File` leaks on Web.
2. **`lib/packages/ai_assistant/`**
   - **Catalog Expansion (`ai_model_catalog_data.dart` & `ai_engine_datasource_io.dart`)**:
     Add ungated **Apache-2.0** catalog entries and map them in `_resolveCatalogVariant`:
     - **2 GB RAM (Text PDFs)**: existing `qwen3-0.6b-dynamic-int4` (345 MB, multilingual text). *(No tiny VLM added for 2 GB since non-English worldwide scripts require >=4 GB VLMs.)*
     - **4 GB RAM**: `qwen3.5-0.8b` (`LiteRtLmModels.qwen3_5_0_8b.dynamicWi8`, 791 MB, multilingual text) + `qwen3.5-0.8b-vl` (`LiteRtLmModels.qwen3_5_0_8b.vlInt8`, 1,304 MB, multilingual vision).
     - **6 GB RAM**: `qwen2-vl-2b` (`LiteRtLmModels.qwen2Vl2b.generic`, 1,783 MB, multilingual vision) + existing `qwen2.5-1.5b-instruct-q8` (1,598 MB, multilingual text).
     - **8 GB+ RAM**: Existing `gemma-4-e2b-it` (2,588 MB, `supportsImage: true`, `licenseLabel: 'Apache-2.0'`) and `gemma-4-e4b-it` (3,660 MB, `supportsImage: true`, `licenseLabel: 'Apache-2.0'`).
     - **Web (`kIsWeb`)**: `gemma-4-e2b-it-web-gpu` (`LiteRtLmModels.gemma4E2bIt.webGpu`, 2,341 MB, `supportsImage: true`, `isWebBundle: true`).
     - *(Note: Update `AiModelCatalogData` `licenseLabel` on `gemma-4-*` to `'Apache-2.0'` matching `litert_catalog.g.dart`.)*
   - **Web Engine & Capability (`ai_engine_datasource_web.dart`, `ai_device_capability_web.dart`, `ai_engine_datasource_factory.dart`)**:
     - Use conditional `if (dart.library.js_interop)` alongside `if (dart.library.io)`.
     - Initialize `FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()], webStorageMode: WebStorageMode.streaming)` on Web.
     - Detect WebGPU (`navigator.gpu != null`) in `ai_device_capability_web.dart` (`isWeb: true`, `supportsWebGpu: bool`, `isSupportedPlatform: supportsWebGpu`).
     - Add `AiAccessPolicy.canAccessMenuImport(...)` (allows Web for Menu Import + privileged roles) while keeping `AiAccessPolicy.canAccess(...)` (`AiAssistantPage`) blocked on Web. Also ensure `AiAssistantRepositoryImpl.getModelsSnapshot` lists `isWebBundle: true` models when `capability.isWeb` without requiring native `AiImageAttachmentHelper`.
   - **Structured Extraction Engine Contract (`ai_engine_datasource.dart`)**:
     - Add `Future<String> runStructuredExtraction({ required String systemInstruction, required String userPrompt, required AiInferenceBackend preferredBackend, required AiModelPreset? activePreset, bool supportsGpu = true, Uint8List? imageBytes, Map<String, dynamic>? jsonSchema, })`.
     - Uses a dedicated short-lived `openSession` (no `AiCafeToolRegistry` bloat, `enableThinking: false` when speed/schema matter, `ResponseFormat.jsonSchema` when supported on native CPU/GPU, graceful prompt-JSON fallback on Web/unsupported targets), freeing the session immediately in `finally`.
3. **`lib/packages/menu_item/` (Menu AI Import Sub-module)**
   - **Domain**:
     - `domain/entities/menu_import_models.dart`:
       - `MenuPdfInspection` (`totalPages`, `pages: List<MenuPdfPageInspection>`, `recommendedMode: PdfExtractionMode` (`imagesAndOcr` vs `textOnly`), `totalMeaningfulImages`).
       - `MenuExtractionCarryOverContext` (`pageNumber`, `detectedFooterText`, `activeCategoryName`, `activeSubcategoryName`, `activeFoodType`, `pageTitleOrCoverCue`).
       - `ExtractedMenuDraft` (`categories: List<DraftCategoryGroup>`, `items: List<ExtractedMenuItemDraft>`, `warnings: List<String>`, `usedEngineLabel`).
       - `ExtractedMenuItemDraft` (`id`, `translatedName`, `originalName`, `translatedDescription`, `targetLanguage` (default `'English'`), `categoryName`, `subcategoryName`, `foodType`, `durationMinutes` = 5, `isSimpleVariation`, `variations: List<ExtractedVariationDraft>`, `includeInSave: bool`, `sourcePage: int`).
     - `domain/services/menu_pdf_inspector.dart`: Inspects PDFs with `syncfusion_flutter_pdf` (`extractTextLines` per page -> `nonWhitespaceChars >= 25`) and `pdfrx` (`loadImages()` filtering `<12 px` specks).
     - `domain/services/syncfusion_spatial_menu_parser.dart`: Groups `TextLine`s into top header, bottom ~12% footer, and row/column grid (`bounds.top` clustering, `bounds.left` column splitting), detects bold/large-font Category & Subcategory headers, and extracts deterministic `ExtractedMenuDraft` (with optional local LLM cleanup/translation pass when non-ASCII/non-English text is detected).
     - `domain/services/menu_ai_json_parser.dart`: Repairs/parses model JSON, enforces `costPrice = (sellingPrice * 0.70)` rounded to 2 decimals, defaults `duration = 5` mins, normalizes `foodType` against `_foodTypes` (`Vegetarian`, `Non-Vegetarian`, `Vegan`, `Ovo-Vegetarian`, etc.), and merges/propagates `MenuExtractionCarryOverContext` across pages.
     - `domain/usecases/save_extracted_menu_usecase.dart`:
       1. Fetches existing `MenuCategory` and `MenuSubcategory` lists.
       2. Creates missing categories via `AddMenuCategoryUseCase` (case-insensitive trimmed match; deduplicated in-batch).
       3. Creates missing subcategories linked to `categoryId` via `AddMenuSubcategoryUseCase`.
       4. Inserts checked items & `MenuItemVariation`s via `AddMenuItemUseCase` (`creationDate`/`modificationDate` ISO timestamps, `hashId` UUIDv4, `purchaseUnit = 'Unit'`, `quantity = '1'`).
   - **Presentation**:
     - `presentation/bloc/menu_import_cubit.dart` (+ `_state.dart`, `sealed class` with `part`/`part of`).
     - `presentation/pages/menu_item_import/menu_item_import_review_screen.dart` (+ `_actions.dart`, `widget/` including `menu_import_empty_view.dart`, `menu_import_pdf_mode_dialog.dart`, `menu_import_model_download_dialog.dart`, `menu_import_item_card.dart`).
     - Entry button in `MenuItemListScreen` `AppBar` actions (`Icons.document_scanner_outlined` / localized tooltip *"AI Import Menu"*).

### 5.2 User & Data Flows
1. **Tap AI Import on `MenuItemListScreen`** $\rightarrow$ opens `MenuSourcePickerSheet` (`showResponsiveModal`):
   - Mobile: `[Camera (System App)]` | `[File Picker (Images / PDF)]`
   - Web: `[DropTarget Drag & Drop]` | `[Browse Files (Images / PDF)]`
2. **If PDF is selected**:
   - Run `MenuPdfInspector` (~50–150 ms) $\rightarrow$ open **Mode 2 PDF Dialog** (`AlertDialog` / `showResponsiveModal`) pre-selecting **PDF containing images** (`pdfrx`) or **Only text contents** (`syncfusion_flutter_pdf`) based on scan results.
3. **Model Availability Check before Image/AI Extraction**:
   - *Text-only PDF with ASCII/English*: Deterministic spatial parser runs immediately (0 MB model required; if non-English text is detected and a local text model is missing, show the download `AlertDialog` for translation).
   - *Images / Scanned PDF / Hybrid PDF / Non-English Translation*:
     - Check installed models via `AiAssistantRepository`:
       - **On Mobile**:
         - If a suitable model is **already installed** (and policy consented): skip download UI and proceed straight to extraction.
         - If **no suitable model is installed yet (first time only)**: show the **First-Time Model Download Confirmation `AlertDialog`** listing the detected RAM tier, exact model display name & `.litertlm` file name (`Qwen3 0.6B` / `Qwen3.5 0.8B-VL` / `Qwen2-VL 2B` / `Gemma 4 E2B IT` / `Gemma 4 E4B IT`), size in MB/GB, local-only privacy assurance, and embedded `AiPolicyConsent` acknowledgment (calling `acceptPolicyConsent()` on confirm). Upon tapping **Accept & Download**, show the **live downloading files UI** (active `.litertlm` file name, live `%`, progress bar, cancel button, backed by `AiAssistantRepository.downloadPresetModel`) until completion, then automatically proceed to extraction.
       - **On Web**: If `supportsWebGpu == true` and `gemma-4-e2b-it-web-gpu` isn't cached yet (first time only), show an opt-in **First-Time Enable Browser AI `AlertDialog`** listing the `.litertlm` file (`gemma-4-E2B-it-gpu.litertlm`, 2.34 GB OPFS cache), `AiPolicyConsent` acknowledgment, and live download progress once confirmed; once cached, skip straight to extraction. If WebGPU is unavailable, keep Text-only PDF active and explain cleanly that image OCR requires WebGPU or the mobile app.
4. **Sequential Multi-Page Extraction & Background English Translation**:
   - Maintain `MenuExtractionCarryOverContext` across `page 1 .. N` (both sequential camera/file-picker images and PDF pages).
   - Prompt includes: previous page's `activeCategory`, `activeSubcategory`, `activeFoodType`, `footerText`, explicit instructions to:
     - Read row/column alignment and map top section headers $\rightarrow$ `categoryName` / `subcategoryName`.
     - Detect Indian green/red/egg dot icons AND page/header/footer dietary banners (`"Non-Veg Menu"` / `"Veg Menu"` / `"Pure Veg"`), propagating page-level `foodType` unless overridden by item-level indicators or a new page header (e.g., Front = Non-Veg, Back = Veg).
     - Translate all extracted names, categories, subcategories, variations, and optional descriptions into the selected target language (defaulting to **English**, or any worldwide language selected from `TranslatorLanguageModel` / active `LocaleCubit`).
     - Leave `description` as `null` when absent.
     - Extract numeric `sellingPrice` (and compute `costPrice = sellingPrice * 0.70`, `durationMinutes = 5`).
   - On **Hybrid PDF pages** (`hasReadableText && images > 0`), pass both Syncfusion's exact spatial `TextLine` grid *and* `pdfrx`'s rendered PNG so item spelling/prices stay exact while green/red dots and graphic banners are visually recognized.
5. **Draft Review & Batch Save**:
   - Display `MenuItemImportReviewScreen` (`OrientationBuilder` + `shared.ResponsiveLayout`) listing new/existing Categories & Subcategories badges, editable dish cards (name, foodType, category, subcategory, variations, sellingPrice, auto-updated 30%-less `costPrice`, `5 min` cooking time, nullable description, include checkbox).
   - Tapping **Save Selected** executes `SaveExtractedMenuUseCase`, refreshes `MenuCategoryFullListCubit`, `MenuSubcategoryBloc`, and `MenuItemBloc`, and returns to `MenuItemListScreen` with a localized success dialog.

---

## 6. Localization, Theming & UI Standards
- **Proactive Localization**: Add all new keys sorted alphabetically in `assets/locale/locale_en.json` under `menu_item_page` and `ai_assistant_page` (or `common`), add getters in `lib/packages/shared/l10n/locale_keys.dart`, and verify `TrackConstants`. Zero raw UI strings. *(Note: `assets/locale/` currently ships only `locale_en.json`; additional UI `locale_*.json` translation files are left out of scope unless explicitly requested.)*
- **Dual Theme**: Use `Theme.of(context).colorScheme`, `Theme.of(context).textTheme`, and `.withValues(alpha: ...)`—no hardcoded `Colors.white` / `Colors.black` / font sizes.
- **Responsive + Lifecycle**: `OrientationBuilder` + `shared.ResponsiveLayout` on the Review screen, `shared.showResponsiveModal` for sheets/dialogs, explicit controller `.clear()` + `.dispose()` in `State.dispose()`, and `shared.LoadingPage` / `shared.ErrorPage` / dedicated `menu_import_empty_view.dart`.

---

## 7. Left to the Builder (Implementation Plan Scope)
- Exact JSON schema & prompt phrasing + JSON-repair edge-case heuristics inside `menu_ai_json_parser.dart`.
- Exact pixel thresholds for clustering `TextLine.bounds.top` / `.left` into rows/columns and header/footer bands inside `syncfusion_spatial_menu_parser.dart`.
- Exact UI layout polish of `MenuItemImportReviewScreen` and inline variation editing cards.
- Route registration in `MenuItemRoutes` + `AppRoutePath` / `AppRouteName.getTitleForRouteName` (for Web browser tab titles).
- Business-logic unit tests (`SaveExtractedMenuUseCase`, `MenuPdfInspector`, `SyncfusionSpatialMenuParser`, `MenuAiJsonParser`, `MenuImportCubit`)—**only after implementation completes and the user explicitly confirms unit test creation**.
