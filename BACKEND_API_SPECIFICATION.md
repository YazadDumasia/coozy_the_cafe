# Senior API & Backend Engineering Specification: Coozy The Cafe (Go / Golang Stack)

> **Document Type**: Comprehensive API Specification, Screen-to-Click Mapping, and Production Roadmap  
> **Target Stacks**: Rust (`coozy_backend` Axum / SQLx / PostgreSQL 15+ / Redis, migration `v016`, aligned with Flutter Drift `schemaVersion = 3`) & Go Reference (Chi / Gin / Fiber, PostgreSQL 15+, Redis)  
> **Version**: 2.7.0-PROD  
> **Authors**: Senior API Architect & Backend Engineering Lead

---

## Executive Engineering Brief for AI Coding Agents & Backend Developers

> **HOW TO USE THIS SPECIFICATION**:
> You are building a high-throughput, mission-critical Point of Sale (POS), Kitchen Display System (KDS), and Restaurant Resource Management backend engine for **Coozy The Cafe**.
> 
> The client is a multi-platform Flutter application (Mobile, Tablet, Desktop, Web) operating in offline/online hybrid environments. Your backend must act as the **single source of truth for business invariants, inventory deductions, financial integrity, and realtime kitchen synchronization**.

### Core Mission & Responsibilities of the Backend API

1. **Role-Based Access Control (RBAC) & User Activity Audit Logs (`rbac_management`, `activity_tracking`)**:
   - Authenticate staff across all 8 built-in roles (`SuperUser`, `Owner`, `Admin`, `Manager`, `Waiter`, `Cashier`, `Chef`, `Staff`) plus custom tenant roles via `user_roles` and per-user additive `user_permissions` (`GET/PUT /admin/users/{user_hash_id}/permissions`, `GET/PUT /admin/roles/{role_id}/permissions`).
   - Enforce the `30` Flutter client permission scopes (including `activity:read`, `activity:delete`, `reservations:write`, `sold_out:write`, `expenditure:write`, `ai:use`, plus backend `api_keys:manage` and `system:admin`); default grants give `Chef` `sold_out:write`, `Waiter` `reservations:write`, and lock `activity:delete` strictly to `Owner` and `SuperUser` (never seeded to `Admin` or `Manager`).
   - Expose tier-scoped activity timeline APIs (`/api/v1/activity-logs`, `/api/v1/activity-logs/purge`, `/api/v1/sync/activity-logs/batch`) with automatic `[REDACTED]` credential/secret scrubbing and Redis session blacklists for instant device revocation.

2. **Real-time Table & Floor Management**:
   - Track live dining floor layout and table states (`empty` / `occupied` / `pendingBill` / `reserved`) derived from both open orders (`status NOT IN ('completed', 'paid', 'cancelled')`) and active `seated` walk-in waitlist assignments (`seated_guest_name`, `seated_party_size`, `active_order_id`).
   - Support drag-and-drop sort reordering so staff can customize visual floor layouts.

3. **Menu Catalog, Pricing Engine & Daily Sold-Out Board**:
   - Serve category and subcategory hierarchies, combo bundles, flexible food dietary tags (supporting both legacy slugs `veg`, `non-veg`, `vegan`, `egg` and expanded Flutter labels such as `Vegetarian`, `Lacto-Vegetarian`, `Ovo-Vegetarian`, `Vegan`, `Non-Vegetarian`, `Seafood`, `Gluten-Free`, etc. up to `50` chars), split preparation durations (`duration` in minutes + optional `duration_seconds` `0..=59`), nullable dish `description`, and dish variations supporting optional nullable `name` (simple-item default fallback to item name) and string-or-number `quantity` (`VARCHAR(50)`, defaulting `'Unit'` to `'1'`).
   - Provide a real-time Daily Sold-Out Board (`GET /sold-out-board`, `PATCH /menu/items/{hash_id}/availability`, `PATCH /menu/items/{hash_id}/variations/{variation_hash_id}/availability`, `POST /sold-out-board/reset-all`, accepting `sold_out:write` alongside `menu:write`) and invalidate Redis menu caches whenever prices or daily availability change.

4. **Waiter POS, Walk-In Waitlist & Kitchen Display System (KDS)**:
   - Manage walk-in guest waitlists (`GET/POST /waitlist`, `PATCH /waitlist/{hash_id}/seat`, `PATCH /waitlist/{hash_id}/status`, `DELETE /waitlist/history`) across the 6-state lifecycle (`waiting`, `notified` / Table Ready, `seated`, `completed`, `cancelled`, `no_show`) with seating preferences (`indoor`, `outdoor`, `window`, `quiet`), atomic table seating/reassignment, re-queueing back to `waiting`, and optional table menu launch (`navigate_to_menu_on_waitlist_seat`).
   - Handle transactional order placement: find/create customer records, create orders, and save line items in a single atomic database transaction.
   - Stream live kitchen tickets to Chef tablets over WebSockets (`/api/v1/ws/kitchen`).
   - Enforce the Kitchen Finite State Machine: `pending` $\rightarrow$ `preparing` $\rightarrow$ `ready` $\rightarrow$ `served`, automatically progressing parent order states, closing assigned `seated` waitlist entries to `completed` upon order settlement, and broadcasting updates to all screens via Redis Pub/Sub.
   - Record immutable audit trails in `void_refund_logs` for every item void, order cancellation, invoice void, refund, and post-settlement invoice edit (`POST /void-refund-logs`).

5. **Deterministic Checkout, Tipping, Split Bill & Multi-Tender Settlement**:
   - Provide pure computational bill preview (`POST /checkout/calculate`) and split-bill allocation (`POST /checkout/split-bill/preview` for equal or by-items guest splitting) computing multi-tier taxes (CGST/SGST), percentage or flat discounts, extra fees, optional tips (`tip_amount` / `tip_percentage`), and decimal round-offs.
   - Create and settle tamper-proof invoices (`POST /invoices`) supporting single, multi-tender, and partial split-bill payments (`pending_payment` $\rightarrow$ `completed`) using PostgreSQL row-level locks (`SELECT ... FOR UPDATE`), `X-Idempotency-Key` deduplication, and loyalty points accrual.

6. **Inventory Intelligence, Waste Logging, Shelf Counts & Recipe Depletion**:
   - Track raw ingredient stock balances with unit precision (kg, liter, pcs).
   - Execute atomic stock adjustments, categorized food waste logging (`POST /inventory/waste`), and transactional end-of-day batch physical shelf counts (`POST /inventory/shelf-count`).
   - Compute auto-reorder suggestions when stocks dip below `min_threshold` (`stock_thresholds` / `stock_alerts`).
   - Link menu item dishes to raw materials via recipes for accurate COGS (Cost of Goods Sold) calculations.

7. **Staff Attendance, Cash Flow & Expanded Business Intelligence (BI) + Deep Drill-Downs**:
   - Record employee kiosk clock-in/out and leave tracking.
   - Maintain daily cash flow: operating expenses (OPEX, electricity, vendor purchases) vs income.
   - Run aggregated BI analytics across all 21 report dimensions: Sales Trends, Daily/Monthly Sales, Top Selling Items (dual quantity & revenue rankings + period menu totals via `TopSellingItemsAnalytics`), Menu Item Sales, Payment Modes, Sales Dashboard, Business Overview KPIs, Profit & Loss (P&L), BCG Menu Engineering (`star`, `plowhorse`, `puzzle`, `dog`), Peak Hours, Category Sales, Order Types, Customer & Loyalty Insights, Table Performance, Discount & Tax Summaries, Staff Attendance Summaries, Inventory Stock, Purchases, Expenditures, Stock Adjustments, and upgraded AI Demand Insights (deseasonalized Holt-Winters 7-day revenue/order forecasting with damped weekday seasonality, weekday demand patterns, top-15 dish prep forecasts, 7-day reservation prep windows, waste-aware burn-rate & `critical`/`soon`/`watch` reorder recommendations, co-ordered combo opportunities, and structured brief signals).
   - Serve 9 bounded, ledger-backed interactive drill-down endpoints (`/api/v1/reports/drill-down/*`) resolving exact invoice lines, multi-tender payment splits, direct POS checkout items (`order_item_id IS NULL` fallback to `menu_items`/`menu_item_variations` cost & category), staff shift/leave ledgers, stock movement ledgers, and expenditure vouchers.

8. **Offline/Online Edge Synchronization & Conflict Resolution**:
   - Handle full hydration snapshots (`GET /sync/snapshot`), offline mutation batches (`POST /sync/batch-mutations`), chunked high-volume uploads (`POST /sync/orders/batch`, `POST /sync/invoices/batch`, `POST /sync/activity-logs/batch` carrying `mutationIds` and returning `{ processedMutationIds, failures }`), and incremental delta syncs (`GET /sync/pull?cursor=...&entityType=...` returning `cursor` / `server_time` / `serverTime`, plus legacy `POST /sync/push`) across all 32 synced entity types and 6 mutation operations (`CREATE`, `UPDATE`, `DELETE`, `REORDER`, `VOID`, `REFUND`).
   - Emit structured error codes in `failures` (`code` + `message`) so the client's **Sync Conflict Center** (`SyncConflictCenterWidget`) can classify entries as `transient` (retryable), `validation`, `conflict`, `unsupported`, or `unknown` while protecting non-discardable financial `invoices` mutations.
   - Require HTTPS (except loopback development hosts), return `X-Transaction-ID` on every response, and keep request payloads idempotent (`idempotencyKey` embedded on offline invoice/order `CREATE`, `VOID`, and `REFUND` mutations).

9. **Strictly On-Device Local AI Assistant Boundary (`ai_assistant` — No Backend Endpoints)**:
   - The Flutter client includes an on-device AI assistant (`/ai-assistant`, active across Android, iOS, and Linux native targets — disabled exclusively on Web) powered by `flutter_edge_ai` (`^2.9.6`), `flutter_edge_ai_litertlm` (`^1.25.2`), and `memory_info` (`^0.1.0`), gated to `Owner`, `Manager`, `Admin`, and `SuperUser` accounts (with optional `ai:use` RBAC permission scope).
   - **No REST, WebSocket, or Sync endpoints are required for `ai_assistant`**: inference, 9-tier RAM preset scoring (2 GB–32 GB with 512 MB free-RAM reserve), 10 curated ungated `.litertlm` background downloads/local imports (managed with OS progress notifications & Android `dataSync` foreground service via `NotificationApi` / `LocalAiModelDownloadNotifier`), 8 read-only local Drift/report tools, `initialPrompt` / `?prompt=` cross-module handoffs (with `startNewSession: true`), policy consent (`v1.0`), and the 2 Drift tables (`ai_chat_sessions`, `ai_chat_messages`) stay **100% device-local** and are intentionally excluded from PostgreSQL DDL and `sync_queue`.

---

## 1. Global API Standards & Envelope Architecture

To guarantee deterministic error handling, distributed tracing, client observability, and idempotency across Web, Mobile (Flutter), and Desktop clients, all endpoints strictly enforce standard JSON envelopes and HTTP headers.

### 1.1 Mandatory Request & Response Headers

| Header Name | Type | Direction | Requirement | Description |
| :--- | :--- | :--- | :--- | :--- |
| `X-Transaction-ID` | UUIDv4 | Request / Response | **Mandatory** on ALL requests | Unique distributed transaction/trace ID generated per request (e.g. `c542e12a-5a9e-4e42-990a-115f57bb8512`). Echoed back in every response header and body. |
| `X-Idempotency-Key` | UUIDv4 | Request | **Mandatory** on financial/state-changing mutations | Required on `POST /orders`, `POST /invoices`, `POST /inventory/adjust`, `POST /inventory/waste`, `POST /inventory/shelf-count`, `POST /orders/reorder`, `POST /inventory/reorder`, `POST /void-refund-logs`. Prevents duplicate billing and operations. Cached in Redis for 24h. |
| `Authorization` | String | Request | **Mandatory** on all protected routes | Format: `Bearer <JWT_ACCESS_TOKEN>`. Issued on login, validated on every API call. |
| `X-Client-Version` | String | Request | Recommended | Client application version (e.g. `coozy-flutter-web/2.1.0`, `coozy-pos-tablet/1.0.4`). |
| `Content-Type` | String | Both | **Mandatory** for POST/PUT/PATCH | `application/json` (or `multipart/form-data` for file/recipe image uploads). |
| `Accept` | String | Request | Recommended | `application/json` |

---

### 1.2 Master API Directory & Header/Property Contract

The following matrix provides a complete reference for every endpoint in the system, specifying the exact HTTP method, path, required headers, request properties, and expected response codes:

| Package | HTTP Method & Route | Required Headers | Key Request Properties (Body / Query) | Success Status & Envelope Data |
| :--- | :--- | :--- | :--- | :--- |
| **`auth`** | `POST /api/v1/auth/login` | `X-Transaction-ID`, `Content-Type` | `username` (str), `password` (str) | `200 OK` $\rightarrow$ `access_token`, `refresh_token`, `expires_in`, `user` object |
| **`auth`** | `POST /api/v1/auth/register` | `X-Transaction-ID`, `Authorization` (Admin), `Content-Type` | `first_name`, `last_name`, `username`, `email`, `phone_number`, `iso_code`, `gender`, `password`, `role_id` | `201 Created` $\rightarrow$ `hash_id`, `username`, `email`, `role_id` |
| **`auth`** | `POST /api/v1/auth/refresh` | `X-Transaction-ID`, `Content-Type` | `refresh_token` (UUID) | `200 OK` $\rightarrow$ new `access_token`, `expires_in` |
| **`auth`** | `POST /api/v1/auth/change-password` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `current_password`, `new_password`, `confirm_password` | `200 OK` $\rightarrow$ `data: null` (invalidates active refresh tokens) |
| **`table_management`** | `GET /api/v1/tables` | `X-Transaction-ID`, `Authorization` | Query: `?active=true` (bool) | `200 OK` $\rightarrow$ array of tables with `table_no`, `color_value`, `nos_of_chairs`, `occupancy_status`, `active_order_id`, `current_order`, `seated_guest_name`, `seated_party_size` |
| **`table_management`** | `POST /api/v1/tables` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `table_no`, `table_label`, `color_value`, `nos_of_chairs`, `sort_order_index` | `201 Created` $\rightarrow$ created table object with `hash_id` |
| **`table_management`** | `PUT /api/v1/tables/{hash_id}` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `table_no`, `table_label`, `color_value`, `nos_of_chairs`, `sort_order_index`, `is_active` | `200 OK` $\rightarrow$ updated table record |
| **`table_management`** | `DELETE /api/v1/tables/{hash_id}` | `X-Transaction-ID`, `Authorization` | Path: `{hash_id}` (UUID) | `200 OK` $\rightarrow$ `message: Table deleted/deactivated` |
| **`table_management`** | `PUT /api/v1/tables/reorder` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `orders`: `[{ "id": int, "sort_order_index": int }]` | `200 OK` $\rightarrow$ `message: Tables reordered successfully` |
| **`menu_category`** | `GET /api/v1/menu/categories` | `X-Transaction-ID`, `Authorization` | None (cached in Redis) | `200 OK` $\rightarrow$ array of categories with nested `subcategories` |
| **`menu_category`** | `POST /api/v1/menu/categories` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `name` (str), `is_active` (bool) | `201 Created` $\rightarrow$ created category object |
| **`menu_subcategory`** | `POST /api/v1/menu/subcategories` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `category_id` (int), `name` (str), `is_active` (bool) | `201 Created` $\rightarrow$ created subcategory object |
| **`menu_category`** | `PUT /api/v1/menu/categories/reorder` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `orders`: `[{ "id": int, "sort_order_index": int }]` | `200 OK` $\rightarrow$ `message: Categories reordered` |
| **`menu_item`** | `GET /api/v1/menu/items` | `X-Transaction-ID`, `Authorization` | Query: `?category_id=&is_available=&page=&limit=` | `200 OK` $\rightarrow$ array of menu items with variations + pagination `meta` |
| **`menu_item`** | `POST /api/v1/menu/items` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `name`, `description` (nullable), `food_type` (1–50 chars), `duration` (mins), `duration_seconds` (`0..59`), `is_simple_variation`, `quantity` (str/num), `purchase_unit`, `category_id`, `subcategory_id`, `is_today_available`, `variations` array | `201 Created` $\rightarrow$ item object with created `variations` |
| **`menu_item`** | `POST/PUT/PATCH /api/v1/menu/.../variations` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `name` (nullable for simple default), `quantity` (str/num), `purchase_unit`, `duration` (mins), `duration_seconds` (`0..59`), `cost_price`, `selling_price` | `200/201` $\rightarrow$ variation object & synced `is_simple_variation` |
| **`menu_item`** | `PATCH /api/v1/menu/items/{hash_id}/availability` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `is_today_available` (bool), `cascade_variations` (bool) (`menu:write` or `sold_out:write`) | `200 OK` $\rightarrow$ updated item availability (cascades to variations when enabled) |
| **`sold_out_board`** | `GET /api/v1/sold-out-board` | `X-Transaction-ID`, `Authorization` | Query: `?category_id=&status=all\|soldOut\|available` | `200 OK` $\rightarrow$ catalog bundle with `items`, `variations`, and category `soldOutItems` counts |
| **`sold_out_board`** | `PATCH /api/v1/menu/items/{hash_id}/variations/{variation_hash_id}/availability` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `is_today_available` (bool) (`menu:write` or `sold_out:write`) | `200 OK` $\rightarrow$ updated variation availability & synchronized parent item status |
| **`sold_out_board`** | `POST /api/v1/sold-out-board/reset-all` | `X-Transaction-ID`, `Authorization` | None (`menu:write` or `sold_out:write`) | `200 OK` $\rightarrow$ `updated_count` (marks all menu items & variations available today) |
| **`menu_item`** | `PUT /api/v1/menu/items/reorder` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `category_id` (int), `orders`: `[{ "id": int, "sort_order_index": int }]` | `200 OK` $\rightarrow$ `message: Menu items reordered` |
| **`customer`** | `GET /api/v1/customers` | `X-Transaction-ID`, `Authorization` | Query: `?search=9822...` (name or phone) | `200 OK` $\rightarrow$ matching customer list |
| **`customer`** | `POST /api/v1/customers` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `name`, `phone_number`, `iso_code`, `email` | `201 Created` $\rightarrow$ customer object with `hash_id` |
| **`reservation`** | `GET /api/v1/reservations` | `X-Transaction-ID`, `Authorization` | Query: `?date=YYYY-MM-DD&status=` | `200 OK` $\rightarrow$ reservations list |
| **`reservation`** | `POST /api/v1/reservations` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `customer_name`, `customer_mobile`, `booking_date`, `booking_time`, `nos_of_guests`, `table_id`, `remarks` | `201 Created` $\rightarrow$ reservation record with status `1` (confirmed) |
| **`reservation`** | `PATCH /api/v1/reservations/{id}/status` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `status` (int: 0=Pending, 1=Confirmed, 2=Seated, 3=Completed, 4=Cancelled) | `200 OK` $\rightarrow$ updated reservation status |
| **`waiter_order_placement`** | `POST /api/v1/orders` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `table_info_id`, `order_type`, `customer` object, `items` array (`item_id`, `selected_variation_id`, `quantity`, `selling_price`, `cost_price`, `remarks`, `is_parcel`) | `201 Created` $\rightarrow$ `order_hash_id`, `table_no`, `status: "placed"`, `total_items`, `placed_at` |
| **`order_management`** | `POST /api/v1/orders/{order_hash_id}/items` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `items` array to append to running table KOT | `200 OK` $\rightarrow$ updated order ticket |
| **`order_management`** | `GET /api/v1/orders` | `X-Transaction-ID`, `Authorization` | Query: `?status=placed,inProgress,ready` | `200 OK` $\rightarrow$ active orders list with line items |
| **`order_management`** | `POST /api/v1/orders/reorder` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `previous_order_hash_id`, `new_table_info_id`, `order_type` | `201 Created` $\rightarrow$ newly cloned active order ticket |
| **`kitchen_management`** | `GET /api/v1/ws/kitchen` | Query: `?token=<JWT>` | WebSocket handshake upgrade | `101 Switching Protocols` $\rightarrow$ bidirectional event stream (`ORDER_PLACED`, `ITEM_STATUS_CHANGED`) |
| **`kitchen_management`** | `PATCH /api/v1/kitchen/items/{item_id}/status` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `status` (str: `preparing`, `ready`, `served`, `cancelled`) | `200 OK` $\rightarrow$ `item_id`, `order_id`, `status`, broadcast to WebSocket hub |
| **`walk_in_waitlist`** | `GET /api/v1/waitlist` | `X-Transaction-ID`, `Authorization` | Query: `?status=waiting\|seated\|history\|all` (`waiting` includes `waiting`+`notified`; `history` includes `completed`+`cancelled`+`no_show`) | `200 OK` $\rightarrow$ waitlist entries ordered by `joined_at` ASC |
| **`walk_in_waitlist`** | `POST /api/v1/waitlist` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `guest_name`, `party_size`, `phone_number`, `seating_preference`, `notes` | `201 Created` $\rightarrow$ created waitlist entry (`status: "waiting"`) |
| **`walk_in_waitlist`** | `PUT /api/v1/waitlist/{hash_id}` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `guest_name`, `party_size`, `phone_number`, `seating_preference`, `notes` | `200 OK` $\rightarrow$ updated waitlist guest entry |
| **`walk_in_waitlist`** | `PATCH /api/v1/waitlist/{hash_id}/seat` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `assigned_table_id` (int), `assigned_table_name` (str) | `200 OK` $\rightarrow$ status set to `seated`, `seated_at` recorded/preserved on table change |
| **`walk_in_waitlist`** | `PATCH /api/v1/waitlist/{hash_id}/status` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `status` (`waiting`, `notified`, `seated`, `completed`, `cancelled`, `no_show`) | `200 OK` $\rightarrow$ updated status (`waiting` clears table assignment & `seated_at`) |
| **`walk_in_waitlist`** | `DELETE /api/v1/waitlist/history` | `X-Transaction-ID`, `Authorization` | None | `200 OK` $\rightarrow$ `deleted_count` (clears finished/past entries not in `waiting`, `notified`, `seated`) |
| **`void_refund_log`** | `GET /api/v1/void-refund-logs` | `X-Transaction-ID`, `Authorization` | Query: `?event_type=&search=&from=&to=&limit=&offset=` | `200 OK` $\rightarrow$ filtered audit logs + `VoidRefundSummary` aggregates |
| **`void_refund_log`** | `POST /api/v1/void-refund-logs` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `event_type`, `reference_type`, `reference_id`, `order_id`, `invoice_id`, `table_name`, `item_name`, `quantity`, `amount_affected`, `reason_code`, `reason_label`, `custom_notes`, `performed_by` | `201 Created` $\rightarrow$ immutable audit log entry with `hash_id` |
| **`checkout`** | `POST /api/v1/checkout/calculate` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `cart_items`, `applied_discounts`, `applied_taxes`, `applied_other_charges`, `tip_amount`, `tip_percentage`, `is_round_off_enabled` | `200 OK` $\rightarrow$ `subtotal`, `taxable_base`, `total_taxes`, `total_discounts`, `total_other_charges`, `tip_amount`, `rounding_amount`, `grand_total` |
| **`checkout`** | `POST /api/v1/checkout/split-bill/preview` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `mode` (`equal` \| `byItems`), `guest_count`, `cart_items`, `summary`, `shares` | `200 OK` $\rightarrow$ `SplitBillSession` with per-guest `allocated_total` & penny-remainder distribution |
| **`invoice_management`** | `POST /api/v1/invoices` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `order_id`, `customer_id`, `payment_mode_id`, `tax_percentage`, `taxable_amount`, `tax_cost`, `discount_amount`, `total_cost`, `net_payment_amount`, `record_amount_paid`, `tip_amount`, `tip_percentage`, `cash_received`, `change_amount`, `split_bill_session`, `transactions` (multi-tender array) | `201 Created` $\rightarrow$ `invoice_hash_id`, `invoice_number`, `net_payment_amount`, `record_amount_paid`; sets order `completed` & closes any `seated` waitlist entry on that table (or `pending_payment` on partial split) |
| **`invoice_management`** | `GET /api/v1/invoices/{invoice_hash_id}` | `X-Transaction-ID`, `Authorization` | Path: `{invoice_hash_id}` (UUID) | `200 OK` $\rightarrow$ full invoice details with items, `payment_method_details`, and payment transactions |
| **`inventory`** | `GET /api/v1/inventory` | `X-Transaction-ID`, `Authorization` | Query: `?low_stock_only=false` (bool) | `200 OK` $\rightarrow$ raw material inventory list |
| **`inventory`** | `POST /api/v1/inventory` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `name`, `unit` (kg/l/pcs), `current_stock`, `minimum_stock_threshold`, `cost_per_unit` | `201 Created` $\rightarrow$ inventory item record |
| **`inventory`** | `POST /api/v1/inventory/adjust` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `inventory_id`, `adjustment_type` (`add`/`remove`), `adjusted_qty`, `reason` | `200 OK` $\rightarrow$ atomic stock adjustment result with `previous_stock`, `new_stock` |
| **`waste_and_shelf`** | `POST /api/v1/inventory/waste` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `inventory_id`, `wasted_qty`, `reason_code`, `note` | `200 OK` $\rightarrow$ decremented stock + `Waste:` audit entry in `inventory_stock_adjustments` |
| **`waste_and_shelf`** | `POST /api/v1/inventory/shelf-count` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `counts` (`[{ "inventory_id": int, "counted_stock": float }]`), `reason` | `200 OK` $\rightarrow$ atomic batch summary (`adjusted_count`, `unchanged_count`, `total_added`, `total_removed`) |
| **`inventory_intelligence`** | `GET /api/v1/inventory/reorder-suggestions` | `X-Transaction-ID`, `Authorization` | None | `200 OK` $\rightarrow$ array of items where `current_stock <= minimum_stock_threshold` |
| **`inventory_intelligence`** | `POST /api/v1/inventory/reorder` | `X-Transaction-ID`, `Authorization`, `X-Idempotency-Key`, `Content-Type` | `inventory_id`, `supplier_name`, `reorder_quantity`, `unit_price`, `notes` | `201 Created` $\rightarrow$ purchase order entry generated from alert |
| **`purchase`** | `GET /api/v1/purchases` | `X-Transaction-ID`, `Authorization` | Query: `?page=1&limit=20` | `200 OK` $\rightarrow$ list of vendor purchases with line items |
| **`purchase`** | `POST /api/v1/purchases` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `vendor_name`, `bill_number`, `purchase_date`, `total_amount`, `items` array (`inventory_id`, `quantity`, `rate`, `total`) | `201 Created` $\rightarrow$ purchase record + atomic inventory stock increment |
| **`staff_management`** | `GET /api/v1/staff/employees` | `X-Transaction-ID`, `Authorization` (Admin/Manager) | None | `200 OK` $\rightarrow$ list of staff employees with roles |
| **`staff_management`** | `POST /api/v1/attendance/check-in` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `employee_id` (int) | `200 OK` $\rightarrow$ attendance log with `check_in` timestamp |
| **`staff_management`** | `POST /api/v1/attendance/check-out` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `employee_id` (int) | `200 OK` $\rightarrow$ attendance log with `check_out` timestamp |
| **`staff_management`** | `POST /api/v1/staff/leaves` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `employee_id`, `start_date`, `end_date`, `reason` | `201 Created` $\rightarrow$ leave request entry |
| **`expenditure`** | `GET /api/v1/expenditures/categories` | `X-Transaction-ID`, `Authorization` | None | `200 OK` $\rightarrow$ expense category list |
| **`expenditure`** | `POST /api/v1/expenditures` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `category_id`, `title`, `amount`, `expenditure_type` (`EXPENSE`/`INCOME`), `reference_type`, `date`, `description` | `201 Created` $\rightarrow$ expense entry |
| **`recipes`** | `GET /api/v1/recipes` | `X-Transaction-ID`, `Authorization` | Query: `?menu_item_id=14` | `200 OK` $\rightarrow$ recipe instructions and mapped ingredient inventory list |
| **`recipes`** | `POST /api/v1/recipes` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `menu_item_id`, `variation_id`, `instructions`, `prep_time_minutes`, `ingredients` array (`inventory_id`, `quantity_required`, `unit`) | `201 Created` $\rightarrow$ saved recipe record |
| **`combo_engine`** | `PUT /api/v1/combos/reorder` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `orders`: `[{ "id": int, "sort_order_index": int }]` | `200 OK` $\rightarrow$ `message: Combos reordered` |
| **`reports`** | `GET /api/v1/reports/sales-trends` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&format=daily\|weekly\|monthly\|yearly` | `200 OK` $\rightarrow$ period sales, tax, discounts, net total, costs, profit margins |
| **`reports`** | `GET /api/v1/reports/daily-sales` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ daily invoice count, revenue, COGS, profit, profit margin % |
| **`reports`** | `GET /api/v1/reports/monthly-sales` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ monthly invoice count, revenue, COGS, profit, growth summary |
| **`reports`** | `GET /api/v1/reports/top-selling-items` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&limit=15` | `200 OK` $\rightarrow$ `top_by_quantity`, `top_by_revenue`, `total_menu_quantity`, `total_menu_revenue` |
| **`reports`** | `GET /api/v1/reports/menu-item-sales` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&format=daily\|weekly\|monthly\|yearly&item_name=` | `200 OK` $\rightarrow$ item-level quantity, revenue, cost & profit breakdown by period |
| **`reports`** | `GET /api/v1/reports/payment-modes` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ cash vs UPI vs card distribution |
| **`reports`** | `GET /api/v1/reports/sales-dashboard` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ consolidated sales KPIs, averages, taxes, discounts & net margin |
| **`reports`** | `GET /api/v1/reports/business-overview` | `X-Transaction-ID`, `Authorization` | Query: `?today_start=&today_end=&yesterday_start=&yesterday_end=` | `200 OK` $\rightarrow$ today vs yesterday revenue, orders, AOV, net profit, low/out-of-stock KPIs |
| **`reports`** | `GET /api/v1/reports/profit-loss` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ P&L statement (`gross_sales`, `net_revenue`, `total_cogs`, `gross_profit`, `other_income`, `total_purchases`, `total_expenditure`, `net_profit`, margin %) |
| **`reports`** | `GET /api/v1/reports/menu-engineering` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ BCG quadrant classification (`star`, `plowhorse`, `puzzle`, `dog`), margin & volume |
| **`reports`** | `GET /api/v1/reports/peak-hours` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ hourly order count, revenue, and AOV (`0`–`23`) |
| **`reports`** | `GET /api/v1/reports/category-sales` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ quantity sold, revenue, cost, and profit by category |
| **`reports`** | `GET /api/v1/reports/order-types` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ completed/canceled counts, revenue, canceled amount, and AOV by dining mode |
| **`reports`** | `GET /api/v1/reports/customer-insights` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ top customers with `order_count`, `total_spent`, `avg_order_value`, `loyalty_tier`, `points_balance` |
| **`reports`** | `GET /api/v1/reports/table-performance` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ revenue, order count, and AOV per table (`seat_count`) |
| **`reports`** | `GET /api/v1/reports/discount-tax` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ daily `gross_sales`, `total_discount`, `taxable_amount`, `total_tax`, `net_total`, `discount_rate_pct` |
| **`reports`** | `GET /api/v1/reports/staff-attendance` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ per-employee `present_days`, `half_days`, `absent_days`, `attendance_rate_pct` |
| **`reports`** | `GET /api/v1/reports/inventory-stock` | `X-Transaction-ID`, `Authorization` | Query: `?status=all\|low\|out` | `200 OK` $\rightarrow$ ingredient balances, min/reorder thresholds & active alert severities |
| **`reports`** | `GET /api/v1/reports/purchases` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&format=daily\|weekly\|monthly\|yearly` | `200 OK` $\rightarrow$ vendor purchase quantity & procurement spend per item/period |
| **`reports`** | `GET /api/v1/reports/expenditures` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&format=daily\|weekly\|monthly\|yearly` | `200 OK` $\rightarrow$ operating expense vs income cash-flow summary by category |
| **`reports`** | `GET /api/v1/reports/stock-adjustments` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=` | `200 OK` $\rightarrow$ stock additions, waste/spoilage/shelf-count deductions & audit reasons |
| **`reports`** | `GET /api/v1/reports/demand-insights` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&forecast_days=7` | `200 OK` $\rightarrow$ deseasonalized 7-day sales/order forecast, weekday patterns, hourly demand, top-15 dish prep, 7-day reservations, waste-aware burn rate & reorder plan, combo opportunities, BCG & brief signals |
| **`reports`** | `GET /api/v1/reports/drill-down/period-sales` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&kind=period\|paymentMode\|peakHour&period=&format=&payment_method=&hour=` | `200 OK` $\rightarrow$ bounded (`LIMIT 100`) receipt list, top items (`LIMIT 15`), and tender split breakdown |
| **`reports`** | `GET /api/v1/reports/drill-down/category-items` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&category_name=` | `200 OK` $\rightarrow$ category KPI totals & item-level revenue/COGS breakdown (`LIMIT 100`) |
| **`reports`** | `GET /api/v1/reports/drill-down/menu-item` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&item_name=` | `200 OK` $\rightarrow$ dish summary + recent invoice line transactions (`LIMIT 100`) |
| **`reports`** | `GET /api/v1/reports/drill-down/order-channel` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&order_type=` | `200 OK` $\rightarrow$ channel completed/canceled metrics, recent orders (`LIMIT 100`) & top items |
| **`reports`** | `GET /api/v1/reports/drill-down/customer` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&customer_id=` | `200 OK` $\rightarrow$ loyalty profile, recent invoices (`LIMIT 100`), favorite dishes (`LIMIT 15`) & loyalty ledger (`LIMIT 50`) |
| **`reports`** | `GET /api/v1/reports/drill-down/table` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&table_name=` | `200 OK` $\rightarrow$ table seat profile, period orders (`LIMIT 100`) & top ordered items |
| **`reports`** | `GET /api/v1/reports/drill-down/staff-shift` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&employee_id=` | `200 OK` $\rightarrow$ full-period attendance summary, bounded shift logs (`LIMIT 200`) & leave history (`LIMIT 200`) |
| **`reports`** | `GET /api/v1/reports/drill-down/inventory-ledger` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&inventory_id=&item_name=` | `200 OK` $\rightarrow$ current stock, thresholds, active alerts, recent purchases (`LIMIT 100`) & adjustments (`LIMIT 100`) |
| **`reports`** | `GET /api/v1/reports/drill-down/expenditure` | `X-Transaction-ID`, `Authorization` | Query: `?from=&to=&category_name=&type=&period=&format=` | `200 OK` $\rightarrow$ filtered expense/income vouchers (`LIMIT 100`) for tapped category or period |
| **`settings`** | `GET /api/v1/settings/profile` | `X-Transaction-ID`, `Authorization` | Extracted from JWT token context | `200 OK` $\rightarrow$ `user`, `profile`, and `preferences` (including checkout & waitlist feature toggles) |
| **`settings`** | `PUT /api/v1/settings/profile` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `first_name`, `last_name`, `preferred_language`, `theme_mode`, `primary_currency`, `auto_print_kitchen_slip`, `enable_checkout_tip`, `enable_multi_tender_payment`, `enable_split_bill`, `navigate_to_menu_on_waitlist_seat`, etc. | `200 OK` $\rightarrow$ updated profile and preferences |
| **`business_profile`** | `GET /api/v1/settings/business-profile` | `X-Transaction-ID`, `Authorization` | None | `200 OK` $\rightarrow$ cafe name, address, GST, FSSAI |
| **`business_profile`** | `PUT /api/v1/settings/business-profile` | `X-Transaction-ID`, `Authorization` (Admin), `Content-Type` | `cafe_name`, `address_line1`, `city`, `state`, `pincode`, `phone`, `gst_number`, `fssai_license` | `200 OK` $\rightarrow$ updated business profile |
| **`rbac_management`** | `GET /api/v1/admin/roles`, `GET /api/v1/admin/permissions` | `X-Transaction-ID`, `Authorization` (`users:manage`) | Role/permission catalog & per-role grants (`GET/PUT /admin/roles/{role_id}/permissions`, `GET/PUT /admin/users/{user_hash_id}/permissions`) | `200 OK` $\rightarrow$ 8 roles, 30 app permissions (+ backend scopes), user effective/direct permissions |
| **`activity_tracking`** | `GET /api/v1/activity-logs` | `X-Transaction-ID`, `Authorization` (Tier 1/2 or `activity:read`) | Query: `?user_hash_id=&username=&direction=&from_date=&to_date=&op_type=&module=&q=&limit=&offset=` | `200 OK` $\rightarrow$ paginated timeline items (`[REDACTED]` secret diffs), summary KPIs, `can_delete`, `include_owner_tier` |
| **`activity_tracking`** | `POST /api/v1/activity-logs`, `DELETE /api/v1/activity-logs/{hash_id}`, `POST /api/v1/activity-logs/purge` | `X-Transaction-ID`, `Authorization` (Delete/Purge: `Owner`/`SuperUser`/`activity:delete`) | Batch ingest (`batch_session_id`, `chunk_index`, `total_chunks`, `items`); purge (`before_day_key`, `from_day_key`, `to_day_key`, `confirm_all`) | `200 OK` $\rightarrow$ synced `hash_ids` / `deleted_count` + `sync_tombstones` |
| **`synchronise`** | `GET /api/v1/sync/snapshot` | `X-Transaction-ID`, `Authorization` | None (or optional `?cafe_id=`) | `200 OK` $\rightarrow$ full authoritative multi-table snapshot across all 32 entity keys |
| **`synchronise`** | `POST /api/v1/sync/batch-mutations` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `cafeId`, `deviceId`, `batchId`, `clientTimestamp`, `mutations` array | `200 OK` $\rightarrow$ `processedMutationIds`, `successCount`, `failureCount`, `failures` |
| **`synchronise`** | `POST /api/v1/sync/orders/batch`, `invoices/batch`, `activity-logs/batch` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `cafeId`, `deviceId`, `batchSessionId`, `chunkIndex`, `totalChunks`, `batchSize`, `isLastBatch`, `mutationIds`, entity array | `200 OK` $\rightarrow$ `processedMutationIds`, `failures`, & server sync timestamp |
| **`synchronise`** | `GET /api/v1/sync/pull` | `X-Transaction-ID`, `Authorization` | Query: `?cursor=2026-10-18T20:00:00Z&entityType=` (both optional) | `200 OK` $\rightarrow$ delta changes across synced tables + next `cursor` (`server_time` / `serverTime`) |
| **`synchronise`** | `POST /api/v1/sync/push` | `X-Transaction-ID`, `Authorization`, `Content-Type` | `device_id`, `mutations` array (`table`, `action`, `hash_id`, `data`, `created_at`) | `200 OK` $\rightarrow$ applied mutation acknowledgments |

---

### 1.3 Standard Success Envelope (`2xx`)

```json
{
  "success": true,
  "transaction_id": "8f3b2a19-9c56-4b2e-a0e2-63b27b9c41d1",
  "timestamp": "2026-10-18T22:00:00Z",
  "message": "Resource retrieved successfully.",
  "data": {},
  "meta": {
    "page": 1,
    "limit": 20,
    "total_records": 142,
    "total_pages": 8
  }
}
```

---

### 1.4 Standard Error Envelope (`4xx` / `5xx`)

```json
{
  "success": false,
  "transaction_id": "8f3b2a19-9c56-4b2e-a0e2-63b27b9c41d1",
  "timestamp": "2026-10-18T22:00:00Z",
  "error": {
    "code": "INSUFFICIENT_STOCK",
    "message": "The requested item 'Espresso Blend' does not have enough stock.",
    "field_errors": [
      {
        "field": "items[0].quantity",
        "rejected_value": 15,
        "reason": "Available quantity is only 4.2 kg."
      }
    ],
    "help_url": "https://docs.coozythecafe.com/errors/INSUFFICIENT_STOCK"
  }
}
```

#### Canonical Error Code Matrix:
- `VALIDATION_FAILED` (`422 Unprocessable Entity`): Missing/malformed payload attributes.
- `UNAUTHENTICATED` (`401 Unauthorized`): Invalid/expired JWT token or missing credentials.
- `FORBIDDEN` (`403 Forbidden`): Authenticated user lacks permission (`RolePermission`).
- `RESOURCE_NOT_FOUND` (`404 Not Found`): Requested entity UUID does not exist.
- `CONFLICT_STATE` (`409 Conflict`): Unique constraint violation or table already occupied.
- `IDEMPOTENCY_CONFLICT` (`409 Conflict`): Operation already executed for this `X-Idempotency-Key`.
- `INSUFFICIENT_STOCK` (`422 Unprocessable Entity`): Cannot deduct requested inventory balance.
- `INTERNAL_SERVER_ERROR` (`500 Internal Server Error`): Unhandled exception; trace stored in logs.

---

## 2. Universal Enums, Finite State Machines (FSM) & Domain Constants

This section defines every domain enumeration used throughout the system. For PostgreSQL, these should be defined as native `CREATE TYPE ... AS ENUM (...)` or strongly validated `VARCHAR` checks. In Go, these correspond to typed string constants implementing `sql.Scanner`, `driver.Valuer`, and `json.Marshaler`.

### 2.1 Complete Enum Catalog & Mapping

```go
package domain

// ----------------------------------------------------------------------------
// 1. User Roles & Access Control (RBAC)
// ----------------------------------------------------------------------------
type UserRole string

const (
    UserRoleSuperUser UserRole = "superuser"
    UserRoleAdmin     UserRole = "admin"
    UserRoleOwner     UserRole = "owner"
    UserRoleManager   UserRole = "manager"
    UserRoleWaiter    UserRole = "waiter"
    UserRoleCashier   UserRole = "cashier"
    UserRoleChef      UserRole = "chef"
    UserRoleStaff     UserRole = "staff"
)

// ----------------------------------------------------------------------------
// 2. Order Status & Order Item Status (POS & KDS FSM)
// ----------------------------------------------------------------------------
type OrderStatus string

const (
    OrderStatusPlaced         OrderStatus = "placed"          // Order created & sent to kitchen
    OrderStatusInProgress     OrderStatus = "inProgress"      // At least one item is being prepared
    OrderStatusReady          OrderStatus = "ready"           // All items prepared and ready to serve
    OrderStatusServed         OrderStatus = "served"          // Food delivered to table/customer
    OrderStatusPendingPayment OrderStatus = "pending_payment" // Partial split-bill payment recorded
    OrderStatusCompleted      OrderStatus = "completed"       // Bill paid & settled
    OrderStatusCancelled      OrderStatus = "cancelled"       // Voided / Cancelled order
)

type OrderItemStatus string

const (
    OrderItemStatusPending   OrderItemStatus = "pending"   // Waiting for chef to start
    OrderItemStatusPreparing OrderItemStatus = "preparing" // Cooking in kitchen
    OrderItemStatusReady     OrderItemStatus = "ready"     // Cooked & waiting on pass
    OrderItemStatusServed    OrderItemStatus = "served"    // Delivered to customer
    OrderItemStatusCancelled OrderItemStatus = "cancelled" // Cancelled by customer/waiter
)

// ----------------------------------------------------------------------------
// 3. Table Occupancy Status (Floor Layout)
// ----------------------------------------------------------------------------
type TableStatus string

const (
    TableStatusEmpty       TableStatus = "empty"       // Vacant and clean
    TableStatusOccupied    TableStatus = "occupied"    // Customers seated / active order
    TableStatusPendingBill TableStatus = "pendingBill" // Food served, awaiting bill payment
    TableStatusReserved    TableStatus = "reserved"    // Reserved for upcoming party
)

// ----------------------------------------------------------------------------
// 4. Order Types & Dining Modes
// ----------------------------------------------------------------------------
type OrderType string

const (
    OrderTypeDineIn   OrderType = "dine_in"
    OrderTypeTakeaway OrderType = "takeaway"
    OrderTypeDelivery OrderType = "delivery"
)

// ----------------------------------------------------------------------------
// 5. Food Dietary Classifications
// ----------------------------------------------------------------------------
// Both legacy shorthand slugs ('veg', 'non-veg', 'vegan', 'egg') and
// descriptive labels up to 50 trimmed chars (e.g. 'Vegetarian',
// 'Lacto-Vegetarian', 'Ovo-Vegetarian', 'Lacto-Ovo Vegetarian', 'Vegan',
// 'Non-Vegetarian', 'Poultry', 'Red Meat', 'Seafood', 'Gluten-Free', etc.)
// are accepted by backend validation & migrations.
type FoodType string

const (
    FoodTypeVeg        FoodType = "veg"
    FoodTypeNonVeg     FoodType = "non-veg"
    FoodTypeVegan      FoodType = "vegan"
    FoodTypeEgg        FoodType = "egg"
    FoodTypeVegetarian FoodType = "Vegetarian"
    FoodTypeSeafood    FoodType = "Seafood"
)

// ----------------------------------------------------------------------------
// 6. Reservation Status Codes
// ----------------------------------------------------------------------------
type ReservationStatus int

const (
    ReservationStatusPending   ReservationStatus = 0 // Booking requested
    ReservationStatusConfirmed ReservationStatus = 1 // Table locked & confirmed
    ReservationStatusSeated    ReservationStatus = 2 // Guests arrived and seated
    ReservationStatusCompleted ReservationStatus = 3 // Finished dining
    ReservationStatusCancelled ReservationStatus = 4 // Booking cancelled
)

// ----------------------------------------------------------------------------
// 7. Inventory Stock Adjustment Types
// ----------------------------------------------------------------------------
type StockAdjustmentType string

const (
    StockAdjustmentTypeAdd    StockAdjustmentType = "add"    // Stock in (found, opening, returns)
    StockAdjustmentTypeRemove StockAdjustmentType = "remove" // Stock out (wastage, spoilage, theft)
)

// ----------------------------------------------------------------------------
// 8. Staff Attendance & Leave Status
// ----------------------------------------------------------------------------
type AttendanceStatus int

const (
    AttendanceStatusAbsent  AttendanceStatus = 0
    AttendanceStatusPresent AttendanceStatus = 1
    AttendanceStatusHalfDay AttendanceStatus = 2
)

type LeaveStatus int

const (
    LeaveStatusPending  LeaveStatus = 0
    LeaveStatusApproved LeaveStatus = 1
    LeaveStatusRejected LeaveStatus = 2
)

// ----------------------------------------------------------------------------
// 9. Expenditure Categories & Types
// ----------------------------------------------------------------------------
type ExpenditureType string

const (
    ExpenditureTypeExpense ExpenditureType = "EXPENSE" // OPEX, Supplies, Salaries, Utilities
    ExpenditureTypeIncome  ExpenditureType = "INCOME"  // Miscellaneous income, scrap sale
)

type ExpenditureReferenceType string

const (
    ExpenditureRefManual   ExpenditureReferenceType = "MANUAL"
    ExpenditureRefPurchase ExpenditureReferenceType = "PURCHASE"
    ExpenditureRefSalary   ExpenditureReferenceType = "SALARY"
    ExpenditureRefOrder    ExpenditureReferenceType = "ORDER"
)

// ----------------------------------------------------------------------------
// 10. Discount & Fee Types
// ----------------------------------------------------------------------------
type DiscountCalculationType int

const (
    DiscountTypePercentage DiscountCalculationType = 0 // e.g. 10%
    DiscountTypeFlatAmount DiscountCalculationType = 1 // e.g. ₹50 off
)

// ----------------------------------------------------------------------------
// 11. Reports & Period Formats
// ----------------------------------------------------------------------------
type SalesPeriodFormat string

const (
    SalesPeriodDaily   SalesPeriodFormat = "daily"
    SalesPeriodWeekly  SalesPeriodFormat = "weekly"
    SalesPeriodMonthly SalesPeriodFormat = "monthly"
    SalesPeriodYearly  SalesPeriodFormat = "yearly"
)

type ReportType string

const (
    ReportTypeSalesTrends      ReportType = "salesTrends"
    ReportTypeDailySales       ReportType = "dailySales"
    ReportTypeMonthlySales     ReportType = "monthlySales"
    ReportTypeTopSellingItems  ReportType = "topSellingItems"
    ReportTypePaymentModes     ReportType = "paymentModes"
    ReportTypeSalesDashboard   ReportType = "salesDashboard"
    ReportTypeInventoryStock   ReportType = "inventoryStock"
    ReportTypePurchases        ReportType = "purchases"
    ReportTypeExpenditure      ReportType = "expenditure"
    ReportTypeMenuItemSales    ReportType = "menuItemSales"
    ReportTypeStockAdjustments ReportType = "stockAdjustments"
    ReportTypeAiDemandInsights ReportType = "aiDemandInsights"
    ReportTypeProfitAndLoss    ReportType = "profitAndLoss"
    ReportTypeMenuEngineering  ReportType = "menuEngineering"
    ReportTypePeakHours        ReportType = "peakHours"
    ReportTypeCategorySales    ReportType = "categorySales"
    ReportTypeOrderTypes       ReportType = "orderTypes"
    ReportTypeCustomerInsights ReportType = "customerInsights"
    ReportTypeTablePerformance ReportType = "tablePerformance"
    ReportTypeDiscountAndTax   ReportType = "discountAndTax"
    ReportTypeStaffSummary     ReportType = "staffSummary"
)

type MenuQuadrant string

const (
    MenuQuadrantStar      MenuQuadrant = "star"      // High popularity, high margin
    MenuQuadrantPlowhorse MenuQuadrant = "plowhorse" // High popularity, low margin
    MenuQuadrantPuzzle    MenuQuadrant = "puzzle"    // Low popularity, high margin
    MenuQuadrantDog       MenuQuadrant = "dog"       // Low popularity, low margin
)

type ReorderUrgency string

const (
    ReorderUrgencyCritical ReorderUrgency = "critical" // Out of stock or <= 2.5 days left
    ReorderUrgencySoon     ReorderUrgency = "soon"     // Below threshold or <= 7 days left
    ReorderUrgencyWatch    ReorderUrgency = "watch"    // Active burn <= 14 days left
)

type InsightsBriefSignalType string

const (
    BriefSignalRevenueMomentum    InsightsBriefSignalType = "revenueMomentum"
    BriefSignalPeakRushWindow     InsightsBriefSignalType = "peakRushWindow"
    BriefSignalUrgentReorder      InsightsBriefSignalType = "urgentReorderAction"
    BriefSignalReservationLoad    InsightsBriefSignalType = "reservationLoad"
    BriefSignalComboOpportunity   InsightsBriefSignalType = "comboOpportunity"
    BriefSignalWasteWatch         InsightsBriefSignalType = "wasteWatch"
    BriefSignalTopStarItem        InsightsBriefSignalType = "topStarItem"
)

type InsightsBriefSeverity string

const (
    BriefSeverityInfo     InsightsBriefSeverity = "info"
    BriefSeverityPositive InsightsBriefSeverity = "positive"
    BriefSeverityWarning  InsightsBriefSeverity = "warning"
    BriefSeverityCritical InsightsBriefSeverity = "critical"
)

// ----------------------------------------------------------------------------
// 12. App Settings, Theme Modes & Thermal Printing
// ----------------------------------------------------------------------------
type ThemeMode string

const (
    ThemeModeSystem ThemeMode = "system"
    ThemeModeLight  ThemeMode = "light"
    ThemeModeDark   ThemeMode = "dark"
)

type ThermalPrinterType string

const (
    ThermalPrinterNetwork       ThermalPrinterType = "network"
    ThermalPrinterBluetooth     ThermalPrinterType = "bluetooth"
    ThermalPrinterUSB           ThermalPrinterType = "usb"
    ThermalPrinterSystemSpooler ThermalPrinterType = "systemSpooler"
)

type ThermalPaperSize string

const (
    ThermalPaperSize58mm ThermalPaperSize = "mm58"
    ThermalPaperSize80mm ThermalPaperSize = "mm80"
)

// ----------------------------------------------------------------------------
// 13. Checkout Split-Bill Modes & Sold-Out Board Filters
// ----------------------------------------------------------------------------
type SplitMode string

const (
    SplitModeEqual   SplitMode = "equal"
    SplitModeByItems SplitMode = "byItems"
)

type SoldOutFilterStatus string

const (
    SoldOutFilterAll       SoldOutFilterStatus = "all"
    SoldOutFilterSoldOut   SoldOutFilterStatus = "soldOut"
    SoldOutFilterAvailable SoldOutFilterStatus = "available"
)

// ----------------------------------------------------------------------------
// 14. Walk-In Waitlist Status & Seating Preferences
// ----------------------------------------------------------------------------
type WaitlistEntryStatus string

const (
    WaitlistStatusWaiting   WaitlistEntryStatus = "waiting"
    WaitlistStatusNotified  WaitlistEntryStatus = "notified"  // Guest notified that table is ready
    WaitlistStatusSeated    WaitlistEntryStatus = "seated"
    WaitlistStatusCompleted WaitlistEntryStatus = "completed" // Table freed manually or upon order settlement
    WaitlistStatusCancelled WaitlistEntryStatus = "cancelled"
    WaitlistStatusNoShow    WaitlistEntryStatus = "no_show"
)

type SeatingPreference string

const (
    SeatingPreferenceAny     SeatingPreference = "any"
    SeatingPreferenceIndoor  SeatingPreference = "indoor"
    SeatingPreferenceOutdoor SeatingPreference = "outdoor"
    SeatingPreferenceWindow  SeatingPreference = "window"
    SeatingPreferenceQuiet   SeatingPreference = "quiet"
)

// ----------------------------------------------------------------------------
// 15. Void, Cancel & Refund Audit Events & Reason Presets
// ----------------------------------------------------------------------------
type VoidRefundEventType string

const (
    VoidRefundEventItemVoid    VoidRefundEventType = "item_void"
    VoidRefundEventOrderCancel VoidRefundEventType = "order_cancel"
    VoidRefundEventInvoiceVoid VoidRefundEventType = "invoice_void"
    VoidRefundEventRefund      VoidRefundEventType = "refund"
    VoidRefundEventInvoiceEdit VoidRefundEventType = "invoice_edit"
)

type VoidReasonPreset string

const (
    VoidReasonWrongItemTapped     VoidReasonPreset = "wrong_item_tapped"
    VoidReasonCustomerChangedMind VoidReasonPreset = "customer_changed_mind"
    VoidReasonTooLongWait         VoidReasonPreset = "too_long_wait"
    VoidReasonOutOfStock          VoidReasonPreset = "out_of_stock"
    VoidReasonQualityIssue        VoidReasonPreset = "quality_issue"
    VoidReasonKitchenMistake      VoidReasonPreset = "kitchen_mistake"
    VoidReasonPricingCorrection   VoidReasonPreset = "pricing_correction"
    VoidReasonOther               VoidReasonPreset = "other"
)

// ----------------------------------------------------------------------------
// 16. Food Waste Reasons, Stock Adjustment Kind & Offline Sync Queue
// ----------------------------------------------------------------------------
type WasteReason string

const (
    WasteReasonSpoiled          WasteReason = "spoiled"
    WasteReasonExpired          WasteReason = "expired"
    WasteReasonDroppedSpilled   WasteReason = "dropped_spilled"
    WasteReasonOvercookedBurned WasteReason = "overcooked_burned"
    WasteReasonQualityReject    WasteReason = "quality_reject"
    WasteReasonOther            WasteReason = "other"
)

type StockAdjustmentLogKind string

const (
    StockAdjKindWaste      StockAdjustmentLogKind = "waste"
    StockAdjKindShelfCount StockAdjustmentLogKind = "shelfCount"
    StockAdjKindManual     StockAdjustmentLogKind = "manual"
)

type SyncOperationType string

const (
    SyncOpCreate  SyncOperationType = "CREATE"
    SyncOpUpdate  SyncOperationType = "UPDATE"
    SyncOpDelete  SyncOperationType = "DELETE"
    SyncOpReorder SyncOperationType = "REORDER"
    SyncOpVoid    SyncOperationType = "VOID"
    SyncOpRefund  SyncOperationType = "REFUND"
)

type SyncQueueStatus string

const (
    SyncStatusPending    SyncQueueStatus = "PENDING"
    SyncStatusProcessing SyncQueueStatus = "PROCESSING"
    SyncStatusFailed     SyncQueueStatus = "FAILED"
    SyncStatusCompleted  SyncQueueStatus = "COMPLETED"
)
```

---

### 2.2 Kitchen Display System (KDS) Finite State Machine (FSM)

The Go backend must enforce strict valid transitions between states:

```mermaid
stateDiagram-v2
    [*] --> Placed: Order submitted by Waiter/Cashier
    Placed --> InProgress: First item marked 'preparing'
    InProgress --> Ready: All non-cancelled items marked 'ready'
    Ready --> Served: Food delivered to table
    Served --> Completed: Bill settled & invoice created
    Placed --> Cancelled: Order voided before preparation
    InProgress --> Cancelled: Voided during preparation
    Completed --> [*]
    Cancelled --> [*]
```

#### Order Item State Progression Rules:
1. When item is `pending`, valid transition is $\rightarrow$ `preparing` or `cancelled`.
2. When item is `preparing`, valid transition is $\rightarrow$ `ready` or `cancelled`.
3. When item is `ready`, valid transition is $\rightarrow$ `served` or `cancelled`.
4. If **all active items** in an order become `ready`, backend automatically sets parent `order.status = "ready"`.
5. If **any active item** in an order becomes `preparing`, backend sets parent `order.status = "inProgress"`.

---

## 3. Complete Database Table Schemas (PostgreSQL 15+ DDL)

Every primary table uses UUID (`UUIDv4`) for external referencing (`hash_id`), standard audit trails (`created_by`, `updated_by`, `created_at`, `updated_at`), soft-delete flags where applicable, and indexed foreign key constraints.

```sql
-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================================
-- 1. ROLES & PERMISSIONS (RBAC)
-- ============================================================================
CREATE TABLE roles (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE permissions (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE role_permissions (
    id SERIAL PRIMARY KEY,
    role_id INT NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    permission_id INT NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(role_id, permission_id)
);

CREATE TABLE user_roles (
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES user_logins(id) ON DELETE CASCADE,
    role_id INT NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, role_id)
);
CREATE INDEX idx_user_roles_role_id ON user_roles(role_id);

CREATE TABLE user_permissions (
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES user_logins(id) ON DELETE CASCADE,
    permission_id INT NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    granted_by_username VARCHAR(100),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, permission_id)
);
CREATE INDEX idx_user_permissions_perm_user ON user_permissions(permission_id, user_id);

CREATE TABLE user_logins (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    username VARCHAR(100) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone_number VARCHAR(30),
    iso_code VARCHAR(10) DEFAULT '+91',
    gender VARCHAR(20),
    password_hash TEXT NOT NULL,
    birth_date DATE,
    role_id INT REFERENCES roles(id) ON DELETE SET NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_user_logins_role ON user_logins(role_id);
CREATE INDEX idx_user_logins_email ON user_logins(email);

-- ============================================================================
-- 2. TABLE & FLOOR LAYOUT MANAGEMENT
-- ============================================================================
CREATE TABLE table_info (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    table_label VARCHAR(100),
    table_no VARCHAR(50) NOT NULL,
    color_value VARCHAR(20),
    sort_order_index INT DEFAULT 0,
    nos_of_chairs INT DEFAULT 2,
    is_active BOOLEAN DEFAULT TRUE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_table_info_sort ON table_info(sort_order_index);
CREATE INDEX idx_table_info_active ON table_info(is_active);

-- ============================================================================
-- 3. MENU CATEGORIES & SUBCATEGORIES
-- ============================================================================
CREATE TABLE menu_categories (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(150) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    position INT DEFAULT 0,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_categories_position ON menu_categories(position);
CREATE INDEX idx_categories_active ON menu_categories(is_active);

CREATE TABLE menu_subcategories (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(150) NOT NULL,
    category_id INT NOT NULL REFERENCES menu_categories(id) ON DELETE CASCADE,
    is_active BOOLEAN DEFAULT TRUE,
    position INT DEFAULT 0,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_subcategories_category_id ON menu_subcategories(category_id);
CREATE INDEX idx_subcategories_position ON menu_subcategories(position);

-- ============================================================================
-- 4. MENU ITEMS & ITEM VARIATIONS (PORTIONS / SIZES)
-- ============================================================================
CREATE TABLE menu_items (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,                                     -- Nullable as of Drift v3
    food_type VARCHAR(50) DEFAULT 'veg',                  -- Flexible 1..50 char dietary label ('veg', 'Vegetarian', 'Seafood', etc.)
    duration INT DEFAULT 15,                              -- Kitchen preparation duration in mins (legacy >= 60 values migrated)
    duration_seconds INT CHECK (duration_seconds IS NULL OR (duration_seconds >= 0 AND duration_seconds <= 59)),
    category_id INT REFERENCES menu_categories(id) ON DELETE SET NULL,
    subcategory_id INT REFERENCES menu_subcategories(id) ON DELETE SET NULL,
    is_today_available BOOLEAN DEFAULT TRUE,
    is_simple_variation BOOLEAN DEFAULT TRUE,
    cost_price NUMERIC(12,2) DEFAULT 0.00,
    selling_price NUMERIC(12,2) DEFAULT 0.00,
    stock_quantity NUMERIC(12,2) DEFAULT 0.00,
    quantity VARCHAR(50),
    purchase_unit VARCHAR(50),
    sort_order_index INT DEFAULT 0,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_menu_items_cat_sub ON menu_items(category_id, subcategory_id);
CREATE INDEX idx_menu_items_available ON menu_items(is_today_available);
CREATE INDEX idx_menu_items_sort ON menu_items(sort_order_index);

CREATE TABLE menu_item_variations (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    menu_item_id INT NOT NULL REFERENCES menu_items(id) ON DELETE CASCADE,
    name VARCHAR(150),                                    -- Nullable for simple-item default variation (Drift v3 / PG v016)
    quantity VARCHAR(50),                                 -- Flexible text portion/unit value (defaults '1' for 'Unit')
    purchase_unit VARCHAR(50),
    is_today_available BOOLEAN DEFAULT TRUE,
    cost_price NUMERIC(12,2) DEFAULT 0.00,
    selling_price NUMERIC(12,2) DEFAULT 0.00,
    stock_quantity INT DEFAULT 0,
    sort_order_index INT DEFAULT 0,
    duration INT DEFAULT 15,                              -- Kitchen preparation duration in mins
    duration_seconds INT CHECK (duration_seconds IS NULL OR (duration_seconds >= 0 AND duration_seconds <= 59)),
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_menu_item_variations_item ON menu_item_variations(menu_item_id);

CREATE TABLE menu_item_reviews (
    id SERIAL PRIMARY KEY,
    item_id INT REFERENCES menu_items(id) ON DELETE CASCADE,
    customer_id INT,
    rating NUMERIC(3,2) CHECK (rating >= 1.0 AND rating <= 5.0),
    review_text TEXT,
    review_date TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_item_reviews_item ON menu_item_reviews(item_id);

-- ============================================================================
-- 5. CUSTOMERS (CRM) & RESERVATIONS
-- ============================================================================
CREATE TABLE customers (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(150),
    phone_number VARCHAR(30) NOT NULL,
    iso_code VARCHAR(10) DEFAULT '+91',
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE UNIQUE INDEX idx_customers_phone_iso ON customers(phone_number, iso_code);
CREATE INDEX idx_customers_name ON customers(name);

CREATE TABLE reservations (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    customer_id INT REFERENCES customers(id) ON DELETE SET NULL,
    customer_name VARCHAR(150),
    phone_number VARCHAR(30),
    iso_code VARCHAR(10),
    table_id INT REFERENCES table_info(id) ON DELETE SET NULL,
    table_name VARCHAR(100),
    reservation_date_time TIMESTAMPTZ NOT NULL,
    number_of_people INT DEFAULT 2,
    status INT DEFAULT 0, -- 0: Pending, 1: Confirmed, 2: Seated, 3: Completed, 4: Cancelled
    occasion VARCHAR(100),
    notes TEXT,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_reservations_datetime ON reservations(reservation_date_time);
CREATE INDEX idx_reservations_customer ON reservations(customer_id);
CREATE INDEX idx_reservations_table ON reservations(table_id);

-- ============================================================================
-- 6. POS ORDERS & KITCHEN ORDER ITEMS (KDS)
-- ============================================================================
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    table_info_id INT REFERENCES table_info(id) ON DELETE SET NULL,
    table_name_text VARCHAR(100),
    customer_id INT REFERENCES customers(id) ON DELETE SET NULL,
    customer_name VARCHAR(150),
    phone_number VARCHAR(30),
    iso_code VARCHAR(10),
    reservation_id INT REFERENCES reservations(id) ON DELETE SET NULL,
    order_type VARCHAR(50) DEFAULT 'dine_in', -- 'dine_in', 'takeaway', 'delivery'
    status VARCHAR(50) DEFAULT 'placed',     -- 'placed', 'inProgress', 'ready', 'served', 'completed', 'cancelled'
    payment_method_name VARCHAR(100),
    payment_method_details TEXT,
    cash_received NUMERIC(12,2) DEFAULT 0.00,
    change_amount NUMERIC(12,2) DEFAULT 0.00,
    subtotal_amount NUMERIC(12,2) DEFAULT 0.00,
    discount_amount NUMERIC(12,2) DEFAULT 0.00,
    tax_amount NUMERIC(12,2) DEFAULT 0.00,
    other_charges_amount NUMERIC(12,2) DEFAULT 0.00,
    grand_total NUMERIC(12,2) DEFAULT 0.00,
    delivery_address TEXT,
    placed_at TIMESTAMPTZ,
    preparation_started_at TIMESTAMPTZ,
    ready_at TIMESTAMPTZ,
    served_at TIMESTAMPTZ,
    is_canceled BOOLEAN DEFAULT FALSE,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_created ON orders(created_at);
CREATE INDEX idx_orders_table ON orders(table_info_id);

CREATE TABLE order_items (
    id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    item_id INT REFERENCES menu_items(id) ON DELETE SET NULL,
    menu_item_id INT REFERENCES menu_items(id) ON DELETE SET NULL,
    selected_variation_id INT REFERENCES menu_item_variations(id) ON DELETE SET NULL,
    quantity INT NOT NULL DEFAULT 1,
    selling_price NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    cost_price NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    status VARCHAR(50) DEFAULT 'pending', -- 'pending', 'preparing', 'ready', 'served', 'cancelled'
    is_menu_item BOOLEAN DEFAULT TRUE,
    remarks TEXT,
    is_parcel BOOLEAN DEFAULT FALSE,
    placed_at TIMESTAMPTZ,
    preparation_started_at TIMESTAMPTZ,
    ready_at TIMESTAMPTZ,
    served_at TIMESTAMPTZ,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_order_items_status ON order_items(status);

-- ============================================================================
-- 7. CHECKOUT CONFIGURATION (TAXES, DISCOUNTS, CHARGES & PAYMENT MODES)
-- ============================================================================
CREATE TABLE taxes (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    rate_percent NUMERIC(6,3) NOT NULL,
    is_default_add BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE discounts (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    value NUMERIC(12,2) NOT NULL,
    is_percentage BOOLEAN DEFAULT FALSE,
    is_default_add BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE extra_charges (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    value NUMERIC(12,2) NOT NULL,
    is_percentage BOOLEAN DEFAULT FALSE,
    is_default_add BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE payment_modes (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    payment_method_name VARCHAR(100) NOT NULL,
    icon_code_point INT,
    icon_font_family VARCHAR(50),
    is_enabled BOOLEAN DEFAULT TRUE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE payment_methods (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    icon_code_point INT NOT NULL,
    icon_font_family VARCHAR(100),
    icon_font_package VARCHAR(100),
    is_enabled BOOLEAN DEFAULT TRUE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_payment_methods_name ON payment_methods(name);

-- ============================================================================
-- 8. INVOICES & PAYMENT TRANSACTIONS
-- ============================================================================
CREATE TABLE invoices (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    order_id INT REFERENCES orders(id) ON DELETE CASCADE,
    customer_id INT REFERENCES customers(id) ON DELETE SET NULL,
    customer_name VARCHAR(150),
    phone_number VARCHAR(30),
    iso_code VARCHAR(10),
    payment_mode_id INT REFERENCES payment_modes(id) ON DELETE SET NULL,
    payment_method_name VARCHAR(100),
    payment_method_details TEXT,
    tax_percentage NUMERIC(6,3) DEFAULT 0.00,
    taxable_amount NUMERIC(12,2) DEFAULT 0.00,
    tax_cost NUMERIC(12,2) DEFAULT 0.00,
    discount_type INT DEFAULT 0, -- 0: percentage, 1: flat
    discount_amount NUMERIC(12,2) DEFAULT 0.00,
    total_cost NUMERIC(12,2) DEFAULT 0.00,       -- Gross subtotal before discounts/taxes
    net_payment_amount NUMERIC(12,2) DEFAULT 0.00, -- Final payable after discounts & taxes
    record_amount_paid NUMERIC(12,2) DEFAULT 0.00,
    cash_received NUMERIC(12,2) DEFAULT 0.00,
    change_amount NUMERIC(12,2) DEFAULT 0.00,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_invoices_created ON invoices(created_at);
CREATE INDEX idx_invoices_order ON invoices(order_id);
CREATE INDEX idx_invoices_customer ON invoices(customer_id);

CREATE TABLE invoice_items (
    id SERIAL PRIMARY KEY,
    invoice_id INT NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
    order_item_id INT REFERENCES order_items(id) ON DELETE SET NULL,
    item_id INT REFERENCES menu_items(id) ON DELETE SET NULL,
    item_name VARCHAR(255) NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    selling_price NUMERIC(12,2) NOT NULL,
    total_price NUMERIC(12,2) NOT NULL,
    tax_percentage NUMERIC(6,3) DEFAULT 0.00,
    tax_amount NUMERIC(12,2) DEFAULT 0.00,
    discount_amount NUMERIC(12,2) DEFAULT 0.00,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_invoice_items_invoice ON invoice_items(invoice_id);

CREATE TABLE payment_transactions (
    id SERIAL PRIMARY KEY,
    invoice_id INT NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
    payment_mode_id INT REFERENCES payment_modes(id) ON DELETE SET NULL,
    payment_method_name VARCHAR(100),
    amount NUMERIC(12,2) NOT NULL,
    transaction_reference VARCHAR(255),
    payment_status VARCHAR(50) DEFAULT 'success',
    created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_payment_tx_invoice ON payment_transactions(invoice_id);

-- ============================================================================
-- 9. INVENTORY, ADJUSTMENTS & PURCHASES
-- ============================================================================
CREATE TABLE inventory (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    short_description TEXT,
    purchase_unit VARCHAR(50) NOT NULL, -- 'kg', 'gm', 'ltr', 'ml', 'pcs'
    current_stock NUMERIC(12,3) DEFAULT 0.000,
    is_enabled BOOLEAN DEFAULT TRUE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_inventory_name ON inventory(name);

CREATE TABLE inventory_stock_adjustments (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    inventory_id INT NOT NULL REFERENCES inventory(id) ON DELETE CASCADE,
    inventory_name VARCHAR(200),
    adjustment_type VARCHAR(20) NOT NULL, -- 'add' or 'remove'
    adjusted_qty NUMERIC(12,3) NOT NULL,
    previous_stock NUMERIC(12,3) NOT NULL,
    new_stock NUMERIC(12,3) NOT NULL,
    reason TEXT,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_stock_adj_inventory ON inventory_stock_adjustments(inventory_id);
CREATE INDEX idx_stock_adj_created ON inventory_stock_adjustments(created_at);

CREATE TABLE purchase (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    inventory_id INT REFERENCES inventory(id) ON DELETE SET NULL,
    name VARCHAR(200),
    purchase_unit VARCHAR(50),
    purchase_qty NUMERIC(12,3) NOT NULL,
    purchase_price NUMERIC(12,2) NOT NULL,
    purchase_date_time TIMESTAMPTZ DEFAULT NOW(),
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_purchase_inventory ON purchase(inventory_id);
CREATE INDEX idx_purchase_datetime ON purchase(purchase_date_time);

-- ============================================================================
-- 10. STAFF MANAGEMENT, ATTENDANCE & LEAVES
-- ============================================================================
CREATE TABLE employees (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(150) NOT NULL,
    phone_number VARCHAR(30) UNIQUE NOT NULL,
    iso_code VARCHAR(10) DEFAULT '+91',
    position VARCHAR(100), -- 'Chef', 'Waiter', 'Manager', 'Cashier', 'Barista'
    joining_date DATE,
    leaving_date DATE,
    start_working_time TIME,
    end_working_time TIME,
    working_hours VARCHAR(20),
    email VARCHAR(255),
    salary NUMERIC(12,2),
    address_line1 TEXT,
    address_line2 TEXT,
    id_proof VARCHAR(100),
    id_proof_number VARCHAR(100),
    total_leaves INT DEFAULT 0,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_employees_phone ON employees(phone_number);
CREATE INDEX idx_employees_position ON employees(position);

CREATE TABLE attendance (
    id SERIAL PRIMARY KEY,
    employee_id INT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    employee_name VARCHAR(150),
    employee_position VARCHAR(100),
    current_status INT DEFAULT 0, -- 0: Absent, 1: Present, 2: Half-Day
    check_in TIMESTAMPTZ,
    check_out TIMESTAMPTZ,
    employee_working_durations VARCHAR(50),
    working_time_durations VARCHAR(50),
    is_deleted BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_attendance_employee ON attendance(employee_id);
CREATE INDEX idx_attendance_checkin ON attendance(check_in);

CREATE TABLE leaves (
    id SERIAL PRIMARY KEY,
    employee_id INT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    employee_name VARCHAR(150),
    employee_position VARCHAR(100),
    current_status INT DEFAULT 0, -- 0: Pending, 1: Approved, 2: Rejected
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    reason TEXT,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_leaves_employee ON leaves(employee_id);
CREATE INDEX idx_leaves_dates ON leaves(start_date, end_date);

-- ============================================================================
-- 11. EXPENDITURE & REVENUE TRACKING (OPEX / CAPEX)
-- ============================================================================
CREATE TABLE expenditure_categories (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(150) NOT NULL,
    type VARCHAR(20) NOT NULL, -- 'EXPENSE' or 'INCOME'
    icon_code_point INT,
    icon_font_family VARCHAR(50),
    color_hex VARCHAR(20),
    is_custom BOOLEAN DEFAULT FALSE,
    is_enabled BOOLEAN DEFAULT TRUE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE expenditures (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    type VARCHAR(20) NOT NULL, -- 'EXPENSE' or 'INCOME'
    category_id INT REFERENCES expenditure_categories(id) ON DELETE SET NULL,
    category_name VARCHAR(150) NOT NULL,
    amount NUMERIC(12,2) NOT NULL,
    party_name VARCHAR(150),
    date TIMESTAMPTZ NOT NULL,
    payment_method VARCHAR(100),
    notes TEXT,
    reference_type VARCHAR(50), -- 'MANUAL', 'PURCHASE', 'SALARY', 'ORDER'
    reference_id INT,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_expenditures_date ON expenditures(date);
CREATE INDEX idx_expenditures_type ON expenditures(type);
CREATE INDEX idx_expenditures_category ON expenditures(category_id);

-- ============================================================================
-- 12. RECIPES & COOKING INSTRUCTIONS
-- ============================================================================
CREATE TABLE recipes (
    id SERIAL PRIMARY KEY,
    recipe_original_name VARCHAR(255) NOT NULL,
    translated_recipe_name VARCHAR(255),
    recipe_original_ingredients TEXT,
    recipe_translated_ingredient_list TEXT,
    recipe_translated_ingredients TEXT,
    recipe_preparation_time_in_mins INT,
    recipe_cooking_time_in_mins INT,
    recipe_total_time_in_mins INT,
    recipe_servings INT,
    recipe_cuisine VARCHAR(100),
    recipe_course VARCHAR(100),
    recipe_diet VARCHAR(100),
    recipe_original_instructions TEXT,
    recipe_translated_instructions TEXT,
    recipe_reference_url TEXT,
    is_bookmark BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_recipes_name ON recipes(recipe_original_name);
CREATE INDEX idx_recipes_bookmark ON recipes(is_bookmark);

CREATE TABLE recipe_images (
    id SERIAL PRIMARY KEY,
    recipe_id INT NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
    file_name VARCHAR(255) NOT NULL,
    base64_data TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_recipe_images_recipe ON recipe_images(recipe_id);

-- ============================================================================
-- 13. USER PROFILES & APP SETTINGS
-- ============================================================================
CREATE TABLE user_profiles (
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL UNIQUE REFERENCES user_logins(id) ON DELETE CASCADE,
    avatar_url TEXT,
    bio TEXT,
    preferred_language VARCHAR(10) DEFAULT 'en',
    theme_mode VARCHAR(20) DEFAULT 'system', -- 'system', 'light', 'dark'
    primary_currency VARCHAR(10) DEFAULT '₹',
    secondary_currency VARCHAR(10) DEFAULT '€',
    enable_secondary_currency BOOLEAN DEFAULT FALSE,
    auto_print_kitchen_slip BOOLEAN DEFAULT FALSE,
    auto_print_customer_receipt BOOLEAN DEFAULT FALSE,
    enable_detailed_item_remarks BOOLEAN DEFAULT TRUE,
    enable_qr_scanner_order_placement BOOLEAN DEFAULT FALSE,
    enable_checkout_tip BOOLEAN DEFAULT TRUE,
    enable_multi_tender_payment BOOLEAN DEFAULT TRUE,
    enable_split_bill BOOLEAN DEFAULT TRUE,
    navigate_to_menu_on_waitlist_seat BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_user_profiles_user ON user_profiles(user_id);

CREATE TABLE app_settings (
    id SERIAL PRIMARY KEY,
    setting_key VARCHAR(100) UNIQUE NOT NULL,
    setting_value TEXT NOT NULL,
    setting_type VARCHAR(20) DEFAULT 'string', -- 'string', 'boolean', 'integer', 'json'
    description TEXT,
    is_public BOOLEAN DEFAULT FALSE,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_app_settings_key ON app_settings(setting_key);

-- ============================================================================
-- 14. COMBO MEALS & VALUE BUNDLES
-- ============================================================================
CREATE TABLE combos (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    original_price NUMERIC(12,2) DEFAULT 0.00,
    selling_price NUMERIC(12,2) DEFAULT 0.00,
    duration INT,
    is_active BOOLEAN DEFAULT TRUE,
    sort_order_index INT DEFAULT 0,
    creation_date TIMESTAMPTZ DEFAULT NOW(),
    modification_date TIMESTAMPTZ DEFAULT NOW(),
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL
);
CREATE INDEX idx_combos_is_active ON combos(is_active);
CREATE INDEX idx_combos_sort_order ON combos(sort_order_index);

CREATE TABLE combo_items (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    combo_id INT NOT NULL REFERENCES combos(id) ON DELETE CASCADE,
    menu_item_id INT NOT NULL REFERENCES menu_items(id) ON DELETE CASCADE,
    variation_id INT REFERENCES menu_item_variations(id) ON DELETE SET NULL,
    quantity INT NOT NULL DEFAULT 1
);
CREATE INDEX idx_combo_items_combo_id ON combo_items(combo_id);
CREATE INDEX idx_combo_items_menu_item_id ON combo_items(menu_item_id);

-- ============================================================================
-- 15. CUSTOMER LOYALTY & POINTS LEDGER
-- ============================================================================
CREATE TABLE customer_loyalty (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    customer_id INT UNIQUE NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    points_balance INT NOT NULL DEFAULT 0,
    lifetime_points_earned INT NOT NULL DEFAULT 0,
    lifetime_points_redeemed INT NOT NULL DEFAULT 0,
    tier VARCHAR(30) NOT NULL DEFAULT 'Bronze', -- 'Bronze', 'Silver', 'Gold', 'VIP'
    total_spent NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    total_visits INT NOT NULL DEFAULT 0,
    last_visit_date TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    modified_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_loyalty_customer_id ON customer_loyalty(customer_id);

CREATE TABLE loyalty_transactions (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    customer_id INT NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    order_id INT REFERENCES orders(id) ON DELETE SET NULL,
    invoice_id INT REFERENCES invoices(id) ON DELETE SET NULL,
    transaction_type VARCHAR(30) NOT NULL, -- 'EARNED', 'REDEEMED', 'ADJUSTED'
    points INT NOT NULL,
    bill_amount NUMERIC(12,2),
    notes TEXT,
    created_date TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_loyalty_tx_customer_id ON loyalty_transactions(customer_id);
CREATE INDEX idx_loyalty_tx_date ON loyalty_transactions(created_date);

-- ============================================================================
-- 16. INVENTORY INTELLIGENCE (THRESHOLDS & STOCK ALERTS)
-- ============================================================================
CREATE TABLE stock_thresholds (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    inventory_id INT UNIQUE NOT NULL REFERENCES inventory(id) ON DELETE CASCADE,
    min_threshold NUMERIC(12,3) NOT NULL DEFAULT 5.000,
    reorder_quantity NUMERIC(12,3) NOT NULL DEFAULT 20.000,
    is_auto_reorder_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    preferred_supplier VARCHAR(200),
    preferred_unit_cost NUMERIC(12,2),
    created_date TIMESTAMPTZ DEFAULT NOW(),
    modified_date TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_stock_threshold_inventory_id ON stock_thresholds(inventory_id);

CREATE TABLE stock_alerts (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    inventory_id INT NOT NULL REFERENCES inventory(id) ON DELETE CASCADE,
    inventory_name VARCHAR(200) NOT NULL,
    current_stock NUMERIC(12,3) NOT NULL,
    min_threshold NUMERIC(12,3) NOT NULL,
    purchase_unit VARCHAR(50),
    severity VARCHAR(30) NOT NULL DEFAULT 'warning', -- 'warning', 'critical', 'out_of_stock'
    status VARCHAR(30) NOT NULL DEFAULT 'active',    -- 'active', 'reordered', 'dismissed'
    created_date TIMESTAMPTZ DEFAULT NOW(),
    resolved_date TIMESTAMPTZ,
    remarks TEXT
);
CREATE INDEX idx_stock_alert_inventory_id ON stock_alerts(inventory_id);
CREATE INDEX idx_stock_alert_status ON stock_alerts(status);
CREATE INDEX idx_stock_alert_created_date ON stock_alerts(created_date);

-- ============================================================================
-- 17. WALK-IN GUEST WAITLIST
-- ============================================================================
CREATE TABLE walk_in_waitlist (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    guest_name VARCHAR(150) NOT NULL,
    party_size INT NOT NULL DEFAULT 2,
    phone_number VARCHAR(30),
    seating_preference VARCHAR(30) DEFAULT 'any', -- 'any', 'indoor', 'outdoor', 'window', 'quiet'
    notes TEXT,
    status VARCHAR(30) NOT NULL DEFAULT 'waiting', -- 'waiting', 'notified', 'seated', 'completed', 'cancelled', 'no_show'
    assigned_table_id INT REFERENCES table_info(id) ON DELETE SET NULL,
    assigned_table_name VARCHAR(100),
    joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    seated_at TIMESTAMPTZ,
    modification_date TIMESTAMPTZ,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL
);
CREATE INDEX idx_walk_in_waitlist_status ON walk_in_waitlist(status);
CREATE INDEX idx_walk_in_waitlist_joined_at ON walk_in_waitlist(joined_at);

-- ============================================================================
-- 18. VOID, CANCEL & REFUND AUDIT LOGS
-- ============================================================================
CREATE TABLE void_refund_logs (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    event_type VARCHAR(40) NOT NULL,     -- 'item_void', 'order_cancel', 'invoice_void', 'refund', 'invoice_edit'
    reference_type VARCHAR(40) NOT NULL, -- 'order_item', 'order', 'invoice'
    reference_id INT,
    order_id INT REFERENCES orders(id) ON DELETE SET NULL,
    invoice_id INT REFERENCES invoices(id) ON DELETE SET NULL,
    table_name VARCHAR(100),
    item_name VARCHAR(255),
    quantity INT NOT NULL DEFAULT 1,
    amount_affected NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    reason_code VARCHAR(80) NOT NULL,
    reason_label VARCHAR(200) NOT NULL,
    custom_notes TEXT,
    performed_by VARCHAR(150),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL
);
CREATE INDEX idx_void_refund_event_type ON void_refund_logs(event_type);
CREATE INDEX idx_void_refund_created_at ON void_refund_logs(created_at);
CREATE INDEX idx_void_refund_order_id ON void_refund_logs(order_id);
CREATE INDEX idx_void_refund_invoice_id ON void_refund_logs(invoice_id);

-- ============================================================================
-- 19. USER ACTIVITY AUDIT LOGS (TIER-SCOPED ACTIVITY TIMELINE)
-- ============================================================================
CREATE TABLE user_activity_logs (
    id SERIAL PRIMARY KEY,
    hash_id UUID DEFAULT uuid_generate_v4() UNIQUE NOT NULL,
    actor_user_id INT REFERENCES user_logins(id) ON DELETE SET NULL,
    actor_user_hash_id UUID,
    actor_username VARCHAR(100) NOT NULL,
    actor_display_name VARCHAR(200) NOT NULL,
    actor_role_name VARCHAR(50) NOT NULL,
    actor_tier INT NOT NULL,              -- 1: owner/superuser/admin, 2: manager/custom, 3: floor staff
    target_user_id INT REFERENCES user_logins(id) ON DELETE SET NULL,
    target_user_hash_id UUID,
    target_username VARCHAR(100),
    target_tier INT,
    operation_type VARCHAR(30) NOT NULL,  -- 'create', 'update', 'delete', 'void_refund', 'rbac', 'auth'
    module VARCHAR(50) NOT NULL,
    entity_type VARCHAR(80) NOT NULL,
    entity_id VARCHAR(100),
    title VARCHAR(255) NOT NULL,
    summary TEXT NOT NULL,
    before_after_json JSONB,
    day_key VARCHAR(10) NOT NULL,         -- 'YYYY-MM-DD'
    created_at_ms BIGINT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_user_activity_logs_created ON user_activity_logs(created_at_ms DESC, id DESC);
CREATE INDEX idx_user_activity_logs_tier_created ON user_activity_logs(actor_tier, target_tier, created_at_ms DESC, id DESC);
CREATE INDEX idx_user_activity_logs_day_created ON user_activity_logs(day_key, created_at_ms DESC, id DESC);
CREATE INDEX idx_user_activity_logs_day_tier_created ON user_activity_logs(day_key, actor_tier, created_at_ms DESC, id DESC);
CREATE INDEX idx_user_activity_logs_actor_created ON user_activity_logs(actor_user_id, created_at_ms DESC, id DESC);
CREATE INDEX idx_user_activity_logs_target_created ON user_activity_logs(target_user_id, created_at_ms DESC, id DESC);
CREATE INDEX idx_user_activity_logs_op_created ON user_activity_logs(operation_type, created_at_ms DESC, id DESC);
CREATE INDEX idx_user_activity_logs_module_created ON user_activity_logs(module, created_at_ms DESC, id DESC);

-- ============================================================================
-- 20. OFFLINE SYNC MUTATION QUEUE (EDGE / DEVICE REPLICATION)
-- ============================================================================
CREATE TABLE sync_queue (
    id SERIAL PRIMARY KEY,
    entity_type VARCHAR(80) NOT NULL, -- 32 SyncEntityType keys (orders, invoices, walk_in_waitlist, void_refund_logs, user_activity_logs, etc.)
    operation VARCHAR(30) NOT NULL,   -- 'CREATE', 'UPDATE', 'DELETE', 'REORDER', 'VOID', 'REFUND'
    record_hash_id UUID,
    payload JSONB NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    retry_count INT NOT NULL DEFAULT 0,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING', -- 'PENDING', 'PROCESSING', 'FAILED', 'COMPLETED'
    last_error TEXT,
    last_attempt_at TIMESTAMPTZ,
    created_by INT REFERENCES user_logins(id) ON DELETE SET NULL,
    updated_by INT REFERENCES user_logins(id) ON DELETE SET NULL
);
CREATE INDEX idx_sync_queue_status ON sync_queue(status);
CREATE INDEX idx_sync_queue_entity_type ON sync_queue(entity_type);
CREATE INDEX idx_sync_queue_created_at ON sync_queue(created_at);

-- NOTE: Client-only Drift tables `ai_chat_sessions` and `ai_chat_messages`
-- (used by the native on-device `ai_assistant` package) do not extend
-- `BaseTable` and are intentionally excluded from PostgreSQL DDL and cloud sync.
```

---

## 4. Screen-by-Screen Click Actions, Handlers & Payloads

---

### Module 4.1: Authentication & Staff Access

#### Screen 2.1.1: `LoginPage`
- **User Action**: User enters username/password and clicks **"Sign In"**.
- **Backend Flow**:
  1. Validate credentials via bcrypt password hashing (`user_logins`).
  2. Verify `is_active == true`.
  3. Generate JWT Access Token (15 mins) and Refresh Token (7 days) in Redis (`refresh_token:<user_id>`).
  4. Emit audit log.

- **Request**: `POST /api/v1/auth/login`
  - **Headers**: `X-Transaction-ID: c542e12a-5a9e-4e42-990a-115f57bb8512`
  - **Body**:
    ```json
    {
      "username": "chef_mario",
      "password": "SecurePassword#2026"
    }
    ```

- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "c542e12a-5a9e-4e42-990a-115f57bb8512",
    "timestamp": "2026-10-18T22:01:00Z",
    "message": "Authentication successful.",
    "data": {
      "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "refresh_token": "7a33ef92-74d1-4471-a477-96a84f3c7e3f",
      "expires_in": 900,
      "user": {
        "hash_id": "d8e3c114-1188-4db8-8d4e-1fc69c79e7c3",
        "first_name": "Mario",
        "last_name": "Rossi",
        "username": "chef_mario",
        "email": "mario@coozycafe.com",
        "role": {
          "id": 7,
          "name": "Chef",
          "permissions": ["orders:read", "kitchen:write", "menu:read", "sold_out:write"]
        }
      }
    }
  }
  ```

- **Error Response (`401 Unauthorized`)**:
  ```json
  {
    "success": false,
    "transaction_id": "c542e12a-5a9e-4e42-990a-115f57bb8512",
    "timestamp": "2026-10-18T22:01:00Z",
    "error": {
      "code": "INVALID_CREDENTIALS",
      "message": "The username or password provided is incorrect."
    }
  }
  ```

---

#### Screen 2.1.2: `SignUpPage` / `NewStaffDialog`
- **User Action**: Manager fills employee details and clicks **"Create Account"**.
- **Request**: `POST /api/v1/auth/register`
  - **Headers**: `X-Transaction-ID: a12d3e4f-5678-90ab-cdef-1234567890ab`, `Authorization: Bearer <ADMIN_TOKEN>`
  - **Body**:
    ```json
    {
      "first_name": "Sarah",
      "last_name": "Jenkins",
      "username": "sarah_cashier",
      "email": "sarah.j@coozycafe.com",
      "phone_number": "9876543210",
      "iso_code": "+91",
      "gender": "Female",
      "password": "TemporaryPassword#123",
      "role_id": 3
    }
    ```
- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "a12d3e4f-5678-90ab-cdef-1234567890ab",
    "timestamp": "2026-10-18T22:02:00Z",
    "message": "User registered successfully.",
    "data": {
      "hash_id": "e4f8812a-3312-4c55-9ab2-882110c921fe",
      "username": "sarah_cashier",
      "email": "sarah.j@coozycafe.com",
      "role_id": 3,
      "created_at": "2026-10-18T22:02:00Z"
    }
  }
  ```

---

### Module 4.2: Table & Dine-in Floor Management

#### Screen 4.2.1: `TableScreen` (Floor Grid & Realtime Status)
- **User Action**: Screen loads or user refreshes floor plan.
- **Backend Flow**:
  1. Retrieve all active tables sorted by `sort_order_index ASC`.
  2. Join with open orders (`status NOT IN ('completed', 'paid', 'cancelled')`) and active `seated` walk-in waitlist entries (`walk_in_waitlist.status = 'seated'`) to calculate real-time occupancy (`pendingBill` > `occupied` > `reserved` > `empty`).
- **Request**: `GET /api/v1/tables?active=true`
  - **Headers**: `X-Transaction-ID: 7b89f012-34cd-56ef-789a-bcde01234567`
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "7b89f012-34cd-56ef-789a-bcde01234567",
    "timestamp": "2026-10-18T22:03:00Z",
    "message": "Tables fetched successfully.",
    "data": [
      {
        "hash_id": "9a12c85e-f001-4477-9812-70b551ac9e22",
        "table_no": "T-01",
        "table_label": "Window Booth",
        "color_value": "#4CAF50",
        "nos_of_chairs": 4,
        "sort_order_index": 1,
        "is_active": true,
        "occupancy_status": "occupied",
        "active_order_id": 482,
        "seated_guest_name": null,
        "seated_party_size": null,
        "current_order": {
          "order_hash_id": "18cf4a90-3382-4112-aef1-344199ba642e",
          "total_items": 3,
          "grand_total": 450.00,
          "placed_at": "2026-10-18T21:45:00Z"
        }
      },
      {
        "hash_id": "22bc3341-d002-4488-8123-90c662bd8f33",
        "table_no": "T-02",
        "table_label": "Center Balcony",
        "color_value": "#9E9E9E",
        "nos_of_chairs": 2,
        "sort_order_index": 2,
        "is_active": true,
        "occupancy_status": "occupied",
        "active_order_id": null,
        "seated_guest_name": "Elena Vance",
        "seated_party_size": 2,
        "current_order": null
      }
    ]
  }
  ```

---

#### Screen 4.2.2: `NewTableInfoDialog` (Create Table)
- **User Action**: Manager fills table parameters and clicks **"Save Table"**.
- **Request**: `POST /api/v1/tables`
  - **Headers**: `X-Transaction-ID: c912384a-1122-3344-5566-778899aabbcc`, `X-Idempotency-Key: f9281a10-4491-4e4b-97e3-0982c7a10245`
  - **Body**:
    ```json
    {
      "table_no": "T-15",
      "table_label": "Rooftop Garden",
      "color_value": "#2196F3",
      "nos_of_chairs": 6,
      "sort_order_index": 15
    }
    ```
- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "c912384a-1122-3344-5566-778899aabbcc",
    "timestamp": "2026-10-18T22:04:00Z",
    "message": "Table created successfully.",
    "data": {
      "hash_id": "b71944ee-5521-4bda-911e-28198f3cc019",
      "table_no": "T-15",
      "table_label": "Rooftop Garden",
      "color_value": "#2196F3",
      "nos_of_chairs": 6,
      "sort_order_index": 15,
      "is_active": true
    }
  }
  ```

---

### Module 4.3: Menu Catalog & Item Customization

#### Screen 4.3.1: `AddEditMenuItem` (Save Dish with Variations)
- **User Action**: Chef adds an item with size variations (e.g. Regular & Large) and clicks **"Save Item"**.
- **Backend Flow**:
  1. Transaction begins (`BEGIN`).
  2. Insert into `menu_items`.
  3. Bulk insert into `menu_item_variations` with foreign key `menu_item_id`.
  4. Invalidate Redis menu cache: `DEL cache:menu:catalog`.
  5. Commit transaction (`COMMIT`).

- **Request**: `POST /api/v1/menu/items`
  - **Headers**: `X-Transaction-ID: dd8192a3-9988-7766-5544-33221100ffaa`
  - **Body**:
    ```json
    {
      "name": "Cappuccino Royale",
      "description": "Double espresso with steamed velvet milk micro-foam",
      "food_type": "Vegetarian",
      "duration": 7,
      "duration_seconds": 30,
      "category_id": 1,
      "subcategory_id": 4,
      "is_today_available": true,
      "is_simple_variation": false,
      "quantity": "1",
      "purchase_unit": "Unit",
      "variations": [
        {
          "name": "Regular (250ml)",
          "quantity": "250",
          "purchase_unit": "Milliliter",
          "duration": 6,
          "duration_seconds": 15,
          "cost_price": 45.00,
          "selling_price": 140.00,
          "stock_quantity": 100,
          "sort_order_index": 1
        },
        {
          "name": "Grande (450ml)",
          "quantity": "450",
          "purchase_unit": "Milliliter",
          "duration": 7,
          "duration_seconds": 30,
          "cost_price": 65.00,
          "selling_price": 190.00,
          "stock_quantity": 100,
          "sort_order_index": 2
        }
      ]
    }
    ```

  *(For simple single-price items with `is_simple_variation: true`, a default variation with `"name": null` and `"quantity": "1"`, `"purchase_unit": "Unit"` is supported; order line displays fall back to the parent dish name whenever variation `name` is `null`.)*

- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "dd8192a3-9988-7766-5544-33221100ffaa",
    "timestamp": "2026-10-18T22:05:00Z",
    "message": "Menu item and variations created successfully.",
    "data": {
      "hash_id": "550e8400-e29b-41d4-a716-446655440000",
      "name": "Cappuccino Royale",
      "food_type": "Vegetarian",
      "duration": 7,
      "duration_seconds": 30,
      "is_simple_variation": false,
      "is_today_available": true,
      "variations": [
        {
          "hash_id": "6ba7b810-9dad-11d1-80b4-00c04fd430c8",
          "name": "Regular (250ml)",
          "quantity": "250",
          "purchase_unit": "Milliliter",
          "duration": 6,
          "duration_seconds": 15,
          "selling_price": 140.00
        },
        {
          "hash_id": "6ba7b811-9dad-11d1-80b4-00c04fd430c8",
          "name": "Grande (450ml)",
          "quantity": "450",
          "purchase_unit": "Milliliter",
          "duration": 7,
          "duration_seconds": 30,
          "selling_price": 190.00
        }
      ]
    }
  }
  ```

---

#### Screen 4.3.2: `MenuItemList` (Toggle Daily Availability)
- **User Action**: Cashier taps availability switch next to "Avocado Toast".
- **Request**: `PATCH /api/v1/menu/items/550e8400-e29b-41d4-a716-446655440000/availability`
  - **Body**:
    ```json
    {
      "is_today_available": false
    }
    ```
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "a9018241-0000-1111-2222-333344445555",
    "timestamp": "2026-10-18T22:06:00Z",
    "message": "Item availability updated.",
    "data": {
      "hash_id": "550e8400-e29b-41d4-a716-446655440000",
      "is_today_available": false
    }
  }
  ```

---

### Module 4.4: Waiter Order Placement & POS Ordering

#### Screen 4.4.1: `WaiterOrderPlacementScreen` (Submit Order to Kitchen)
- **User Action**: Waiter selects Table T-01, adds items to cart with special notes, and taps **"Place Order & Send to Kitchen"**.
- **Backend Flow**:
  1. Transaction begins (`BEGIN`).
  2. Verify Table T-01 exists.
  3. Find or create Customer record by phone number.
  4. Insert order row into `orders` with initial status `placed`.
  5. Bulk insert items into `order_items` with status `pending`.
  6. Publish event `ORDER_PLACED` to Redis pub/sub channel `events:kitchen:orders`.
  7. Commit transaction (`COMMIT`).
  8. Return order hash ID.

- **Request**: `POST /api/v1/orders`
  - **Headers**: 
    - `X-Transaction-ID: 10293847-5647-3829-1029-485761029384`
    - `X-Idempotency-Key: e8271039-4444-1111-8888-999900001111`
  - **Body**:
    ```json
    {
      "table_info_id": 1,
      "order_type": "dine_in",
      "customer": {
        "name": "David Miller",
        "phone_number": "9822019283",
        "iso_code": "+91"
      },
      "items": [
        {
          "item_id": 14,
          "selected_variation_id": 22,
          "quantity": 2,
          "selling_price": 140.00,
          "cost_price": 45.00,
          "remarks": "Extra hot, oat milk please",
          "is_parcel": false
        },
        {
          "item_id": 9,
          "selected_variation_id": null,
          "quantity": 1,
          "selling_price": 220.00,
          "cost_price": 70.00,
          "remarks": "No onions",
          "is_parcel": true
        }
      ]
    }
    ```

- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "10293847-5647-3829-1029-485761029384",
    "timestamp": "2026-10-18T22:07:00Z",
    "message": "Order created and dispatched to kitchen successfully.",
    "data": {
      "order_hash_id": "b3e02819-4a92-4f38-bc01-998811223344",
      "table_no": "T-01",
      "status": "placed",
      "customer_name": "David Miller",
      "total_items": 3,
      "placed_at": "2026-10-18T22:07:00Z"
    }
  }
  ```

---

### Module 4.5: Kitchen Display System (KDS) & Realtime Dispatching

#### Screen 4.5.1: `KitchenPage` (Active Order Stream)
- **User Action**: Kitchen tablet opens KDS view or establishes WebSocket connection.
- **WebSocket Route**: `GET /api/v1/ws/kitchen`
  - **Query Params**: `?token=<JWT_TOKEN>`
  - **Client Received Event on Connect**:
    ```json
    {
      "event": "INITIAL_KITCHEN_STATE",
      "timestamp": "2026-10-18T22:08:00Z",
      "data": [
        {
          "order_id": 482,
          "order_hash_id": "b3e02819-4a92-4f38-bc01-998811223344",
          "table_name": "T-01",
          "order_type": "dine_in",
          "placed_at": "2026-10-18T22:07:00Z",
          "elapsed_minutes": 1,
          "items": [
            {
              "item_id": 1042,
              "name": "Cappuccino Royale (Regular 250ml)",
              "quantity": 2,
              "status": "pending",
              "remarks": "Extra hot, oat milk please",
              "is_parcel": false
            },
            {
              "item_id": 1043,
              "name": "Club Sandwich",
              "quantity": 1,
              "status": "pending",
              "remarks": "No onions",
              "is_parcel": true
            }
          ]
        }
      ]
    }
    ```

---

#### Screen 4.5.2: `KitchenPage` (Chef Clicks "Start Cooking" / "Mark Item Ready")
- **User Action**: Chef taps **"Start Cooking"** on an item.
- **Request**: `PATCH /api/v1/kitchen/items/1042/status`
  - **Headers**: `X-Transaction-ID: fa901238-1234-5678-abcd-ef0123456789`
  - **Body**:
    ```json
    {
      "status": "preparing"
    }
    ```
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "fa901238-1234-5678-abcd-ef0123456789",
    "timestamp": "2026-10-18T22:09:00Z",
    "message": "Item status transitioned to preparing.",
    "data": {
      "item_id": 1042,
      "order_id": 482,
      "status": "preparing",
      "preparation_started_at": "2026-10-18T22:09:00Z"
    }
  }
  ```
- **Broadcast via WebSocket to all terminals**:
  ```json
  {
    "event": "ITEM_STATUS_CHANGED",
    "timestamp": "2026-10-18T22:09:00Z",
    "data": {
      "order_id": 482,
      "item_id": 1042,
      "status": "preparing",
      "parent_order_status": "inProgress"
    }
  }
  ```

---

### Module 4.6: Checkout Calculation, Billing & Invoicing

#### Screen 4.6.1: `CheckoutPage` (Calculate Total with Taxes, Discounts, Tips & Round-off)
- **User Action**: Cashier adjusts taxes, discounts, optional tip (`tip_amount` or `tip_percentage`), or opens checkout preview.
- **Backend Flow**: Runs pure Go `CheckoutCalculator` domain service without database state mutations (`pre_tip_total = taxable_base + total_taxes + total_other_charges`; optional percentage tip computed on `pre_tip_total`).
- **Request**: `POST /api/v1/checkout/calculate`
  - **Headers**: `X-Transaction-ID: abcd1234-5678-90ef-1234-567890abcdef`
  - **Body**:
    ```json
    {
      "cart_items": [
        {
          "name": "Cappuccino Royale",
          "quantity": 2,
          "selling_price": 140.00
        },
        {
          "name": "Club Sandwich",
          "quantity": 1,
          "selling_price": 220.00
        }
      ],
      "applied_discounts": [
        {
          "name": "Happy Hour 10%",
          "value": 10.00,
          "is_percentage": true
        }
      ],
      "applied_taxes": [
        {
          "name": "CGST 2.5%",
          "rate_percent": 2.5
        },
        {
          "name": "SGST 2.5%",
          "rate_percent": 2.5
        }
      ],
      "applied_other_charges": [
        {
          "name": "Packaging Fee",
          "value": 15.00,
          "is_percentage": false
        }
      ],
      "tip_amount": 0.00,
      "tip_percentage": 10.0,
      "is_round_off_enabled": true
    }
    ```

- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "abcd1234-5678-90ef-1234-567890abcdef",
    "timestamp": "2026-10-18T22:10:00Z",
    "message": "Checkout calculation completed.",
    "data": {
      "subtotal": 500.00,
      "total_discounts": 50.00,
      "taxable_base": 450.00,
      "total_taxes": 22.50,
      "total_other_charges": 15.00,
      "tip_amount": 48.75,
      "unrounded_grand_total": 536.25,
      "rounding_amount": -0.25,
      "grand_total": 536.00,
      "applied_tax_details": [
        {
          "name": "CGST 2.5%",
          "rate_percent": 2.5,
          "taxable_subtotal": 450.00,
          "calculated_amount": 11.25
        },
        {
          "name": "SGST 2.5%",
          "rate_percent": 2.5,
          "taxable_subtotal": 450.00,
          "calculated_amount": 11.25
        }
      ],
      "applied_discount_details": [
        {
          "name": "Happy Hour 10%",
          "value": 10.00,
          "is_percentage": true,
          "calculated_amount": 50.00
        }
      ],
      "applied_charge_details": [
        {
          "name": "Packaging Fee",
          "value": 15.00,
          "is_percentage": false,
          "calculated_amount": 15.00
        }
      ]
    }
  }
  ```

---

#### Screen 4.6.2: `CheckoutPage` (Multi-Tender Settlement & Partial/Full Invoice Persistence)
- **User Action**: Cashier chooses single or multi-tender payment (`Cash` + `UPI` + `Card`, or split guest share payment), enters tendered amounts, and taps **"Complete & Print Invoice"** (or **"Pay Share"**).
- **Backend Flow**:
  1. Transaction begins (`BEGIN`).
  2. Lock order row (`SELECT ... FOR UPDATE`) and verify order status is not already `completed`.
  3. Validate payment entries (`transactions`); compute `record_amount_paid = existing_paid + sum(new_transactions)`.
  4. Upsert invoice record in `invoices` (persisting `payment_method_details` JSON including `taxDetails`, `discountDetails`, `chargeDetails`, `tipAmount`, `tipPercentage`, `roundingAmount`, `paymentSplits`, and optional `splitBillSession`).
  5. Replace/sync `invoice_items` and insert new rows into `payment_transactions`.
  6. If `record_amount_paid >= net_payment_amount`, set `orders.status = 'completed'`, automatically transition any `seated` `walk_in_waitlist` record assigned to `orders.table_info_id` to `status = 'completed'`, and award customer loyalty points (`floor(grand_total / 10)` once per order); otherwise set `orders.status = 'pending_payment'`.
  7. Commit transaction (`COMMIT`).

- **Request**: `POST /api/v1/invoices`
  - **Headers**: 
    - `X-Transaction-ID: fedcba98-7654-3210-fedc-ba9876543210`
    - `X-Idempotency-Key: invoice-order-482-unique-key`
  - **Body**:
    ```json
    {
      "order_id": 482,
      "customer_id": 18,
      "payment_mode_id": 1,
      "tax_percentage": 5.0,
      "taxable_amount": 450.00,
      "tax_cost": 22.50,
      "discount_type": 0,
      "discount_amount": 50.00,
      "total_cost": 500.00,
      "net_payment_amount": 536.00,
      "record_amount_paid": 536.00,
      "tip_amount": 48.75,
      "tip_percentage": 10.0,
      "cash_received": 300.00,
      "change_amount": 0.00,
      "payment_method_details": {
        "tipAmount": 48.75,
        "tipPercentage": 10.0,
        "roundingAmount": -0.25,
        "paymentSplits": [
          {
            "id": "tender-1",
            "methodId": "1",
            "methodName": "Cash",
            "appliedAmount": 300.00,
            "cashReceived": 300.00,
            "changeAmount": 0.00
          },
          {
            "id": "tender-2",
            "methodId": "2",
            "methodName": "UPI",
            "appliedAmount": 236.00,
            "cashReceived": 0.00,
            "changeAmount": 0.00,
            "note": "GPay #8841"
          }
        ]
      },
      "transactions": [
        {
          "payment_mode_id": 1,
          "payment_method_name": "Cash",
          "amount": 300.00,
          "transaction_reference": "Tendered: 300.0, Change: 0.0"
        },
        {
          "payment_mode_id": 2,
          "payment_method_name": "UPI",
          "amount": 236.00,
          "transaction_reference": "GPay #8841"
        }
      ]
    }
    ```

- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "fedcba98-7654-3210-fedc-ba9876543210",
    "timestamp": "2026-10-18T22:11:00Z",
    "message": "Invoice generated and order settled successfully.",
    "data": {
      "invoice_hash_id": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
      "invoice_number": "INV-2026-00482",
      "order_id": 482,
      "order_status": "completed",
      "net_payment_amount": 536.00,
      "record_amount_paid": 536.00,
      "tip_amount": 48.75,
      "cash_received": 300.00,
      "change_amount": 0.00,
      "created_at": "2026-10-18T22:11:00Z"
    }
  }
  ```

---

#### Screen 4.6.3: `SplitBillModal` (Equal & By-Items Guest Bill Allocation)
- **User Action**: Cashier taps **"Split Bill"**, picks `equal` or `byItems` mode, adjusts `guest_count` ($\ge 2$) or assigns item quantities per guest, and computes each share before collecting guest payments.
- **Backend Flow**: Runs `SplitBillCalculator`:
  - `equal`: Divides integer cents evenly across `guest_count`, distributing remainder pennies to initial unpaid shares while preserving already-paid shares.
  - `byItems`: Clamps assigned quantities against cart totals, prorates taxes/discounts/charges/tips proportionally (`summary.grand_total / summary.subtotal`), preserves paid shares, and adjusts penny rounding on the last unpaid share once all items are assigned.
- **Request**: `POST /api/v1/checkout/split-bill/preview`
  - **Headers**: `X-Transaction-ID: 11223344-5566-7788-99aa-bbccddeeff00`
  - **Body**:
    ```json
    {
      "mode": "byItems",
      "guest_count": 2,
      "summary": { "subtotal": 500.00, "grand_total": 536.00 },
      "cart_items": [
        { "id": "item_1", "quantity": 2, "line_total": 280.00 },
        { "id": "item_2", "quantity": 1, "line_total": 220.00 }
      ],
      "shares": [
        { "guest_index": 0, "assigned_quantities": { "item_1": 1, "item_2": 1 }, "is_paid": false },
        { "guest_index": 1, "assigned_quantities": { "item_1": 1 }, "is_paid": false }
      ]
    }
    ```
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "11223344-5566-7788-99aa-bbccddeeff00",
    "timestamp": "2026-10-18T22:11:30Z",
    "message": "Split bill session calculated.",
    "data": {
      "mode": "byItems",
      "guest_count": 2,
      "all_shares_paid": false,
      "shares": [
        { "guest_index": 0, "subtotal_share": 360.00, "allocated_total": 385.92, "is_paid": false },
        { "guest_index": 1, "subtotal_share": 140.00, "allocated_total": 150.08, "is_paid": false }
      ]
    }
  }
  ```

---

### Module 4.7: Inventory, Stock Adjustments & Purchasing

#### Screen 4.7.1: `AddEditInventory` / `InventoryStockAdjustment`
- **User Action**: Stock manager notices coffee beans were damaged/used and taps **"Adjust Stock"** with reason.
- **Backend Flow**:
  1. Transaction begins (`BEGIN`).
  2. Acquire row-lock: `SELECT current_stock FROM inventory WHERE id = ? FOR UPDATE`.
  3. Calculate `new_stock = current_stock - adjusted_qty`.
  4. Ensure `new_stock >= 0`.
  5. Update `inventory.current_stock`.
  6. Insert audit trail in `inventory_stock_adjustments`.
  7. Commit transaction (`COMMIT`).

- **Request**: `POST /api/v1/inventory/adjust`
  - **Headers**: `X-Transaction-ID: 55443322-1100-aabb-ccdd-eeff00112233`
  - **Body**:
    ```json
    {
      "inventory_id": 4,
      "adjustment_type": "remove",
      "adjusted_qty": 2.500,
      "reason": "Spilled / Damaged package during storage"
    }
    ```

- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "55443322-1100-aabb-ccdd-eeff00112233",
    "timestamp": "2026-10-18T22:12:00Z",
    "message": "Stock adjusted successfully.",
    "data": {
      "adjustment_hash_id": "77889900-aabb-ccdd-eeff-112233445566",
      "inventory_id": 4,
      "inventory_name": "Arabica Coffee Beans",
      "adjustment_type": "remove",
      "previous_stock": 25.000,
      "adjusted_qty": 2.500,
      "new_stock": 22.500,
      "reason": "Spilled / Damaged package during storage"
    }
  }
  ```

---

#### Screen 4.7.2: `WasteAndShelfCountPage` (Food Waste Logging & End-of-Day Batch Shelf Count)
- **User Action**: Kitchen/inventory staff either logs spoiled/wasted ingredients (`WasteLogTab`) or submits physical end-of-day counts across multiple inventory items at once (`ShelfCountTab`).
- **Backend Flow (Batch Shelf Count)**:
  1. Transaction begins (`BEGIN`), acquiring locks on all target `inventory` rows sorted by `id ASC` to prevent deadlocks.
  2. For each `(inventory_id, counted_stock)`: clamp `< 0` to `0.0`, compute `delta = counted_stock - current_stock`, and skip unchanged items (`|delta| < 0.0001`).
  3. Set `inventory.current_stock = counted_stock` and insert an `add` or `remove` ledger record in `inventory_stock_adjustments` prefixed with `Shelf Count` (or `Waste: <CanonicalLabel>` for waste logs).
  4. Commit transaction (`COMMIT`) and return aggregate counts (`adjusted_count`, `unchanged_count`, `total_added`, `total_removed`).
- **Request (Batch Shelf Count)**: `POST /api/v1/inventory/shelf-count`
  - **Headers**: `X-Transaction-ID: 88990011-2233-4455-6677-8899aabbccdd`, `X-Idempotency-Key: shelf-count-20261213`
  - **Body**:
    ```json
    {
      "reason": "Shelf Count: Closing Night Shift",
      "counts": [
        { "inventory_id": 4, "counted_stock": 21.750 },
        { "inventory_id": 8, "counted_stock": 14.000 }
      ]
    }
    ```
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "88990011-2233-4455-6677-8899aabbccdd",
    "timestamp": "2026-10-18T22:45:00Z",
    "message": "Shelf count batch applied.",
    "data": {
      "adjusted_count": 2,
      "unchanged_count": 0,
      "total_added": 1.500,
      "total_removed": 0.750
    }
  }
  ```

---

### Module 4.8: Staff Attendance & Clock-in/Clock-out

#### Screen 4.8.1: `AttendanceScreen` (Employee Clock-In)
- **User Action**: Employee taps **"Clock In"** on the kiosk or waiter tablet.
- **Request**: `POST /api/v1/attendance/check-in`
  - **Headers**: `X-Transaction-ID: 99887766-5544-3322-1100-aabbccddeeff`
  - **Body**:
    ```json
    {
      "employee_id": 7
    }
    ```
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "99887766-5544-3322-1100-aabbccddeeff",
    "timestamp": "2026-10-18T22:13:00Z",
    "message": "Employee checked in successfully.",
    "data": {
      "attendance_id": 142,
      "employee_id": 7,
      "employee_name": "Lucas Silva",
      "check_in": "2026-10-18T22:13:00Z",
      "current_status": 1
    }
  }
  ```


---

### Module 4.9: Business Intelligence & BI Analytics Reports

#### Screen 4.9.1: `ReportsMain` / `ReportDetail` (Sales Trends & Multi-Source Cost CTE)
- **User Action**: Owner selects date range (From: `2026-10-01` To: `2026-10-18`) and format `daily`.
- **Backend Flow**:
  - Runs aggregated SQL with a multi-source CTE resolving material COGS (`COALESCE(oi.cost_price, mv.cost_price, mi_oi.cost_price, mi_direct.cost_price, 0)`) and category metadata even for direct-checkout `invoice_items` where `order_item_id IS NULL`.
  - Queries execute under `SET LOCAL statement_timeout = '5s'` with Redis response caching (60s–300s TTL by range mutability).
- **Request**: `GET /api/v1/reports/sales-trends?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&format=daily`
  - **Headers**: `X-Transaction-ID: 01020304-0506-0708-090a-0b0c0d0e0f10`
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "01020304-0506-0708-090a-0b0c0d0e0f10",
    "timestamp": "2026-10-18T22:14:00Z",
    "message": "Sales trends report generated successfully.",
    "data": [
      {
        "period": "2026-10-18",
        "total_invoices": 42,
        "total_sales": 18450.00,
        "total_tax": 922.50,
        "total_discount": 1200.00,
        "net_total": 18172.50,
        "total_cost": 5940.00,
        "total_profit": 12232.50,
        "profit_percentage": 205.93
      }
    ]
  }
  ```

#### Screen 4.9.2: `ReportsMain` / `ReportDetail` (Expanded BI Analytics Endpoints)
In addition to `sales-trends`, `daily-sales`, `monthly-sales`, `top-selling-items`, `payment-modes`, `sales-dashboard`, `menu-item-sales`, `inventory-stock`, `purchases`, `expenditures`, `stock-adjustments`, and `demand-insights`, the backend exposes 10 advanced BI views matching `ReportsRepository`:

| Endpoint | Key Response Fields |
| :--- | :--- |
| `GET /api/v1/reports/top-selling-items` | `{ top_by_quantity: [{ item_name, total_quantity, total_revenue, total_cost }], top_by_revenue: [...], total_menu_quantity, total_menu_revenue }` |
| `GET /api/v1/reports/daily-sales` | Array of `{ sale_date, total_invoices, daily_sales, daily_cost, daily_profit, profit_margin_pct }` |
| `GET /api/v1/reports/monthly-sales` | Array of `{ sale_month, total_invoices, monthly_sales, monthly_cost, monthly_profit, profit_margin_pct }` |
| `GET /api/v1/reports/menu-item-sales` | Array of `{ item_name, period, quantity_sold, total_amount, total_cost, total_profit, profit_percentage }` |
| `GET /api/v1/reports/sales-dashboard` | `{ total_revenue, net_profit, total_cost, total_invoices, average_order_value, total_tax, total_discount }` |
| `GET /api/v1/reports/business-overview` | `today_revenue`, `yesterday_revenue`, `revenue_change_pct`, `today_orders`, `today_aov`, `today_other_income`, `today_expenses`, `today_net_profit`, `today_net_margin_pct`, `low_stock_count`, `out_of_stock_count` |
| `GET /api/v1/reports/profit-loss` | `total_invoices`, `gross_sales`, `total_discount`, `total_tax`, `net_revenue`, `total_cogs`, `gross_profit`, `gross_margin_pct`, `other_income`, `total_purchases`, `total_expenditure`, `net_profit`, `net_margin_pct` |
| `GET /api/v1/reports/menu-engineering` | Array of `{ item_name, quantity_sold, revenue, cost, profit, profit_margin_pct, quadrant }` (`star` \| `plowhorse` \| `puzzle` \| `dog`) |
| `GET /api/v1/reports/peak-hours` | Array of `{ hour, order_count, total_revenue, average_order_value }` (`hour`: `0..23`) |
| `GET /api/v1/reports/category-sales` | Array of `{ category_name, quantity_sold, total_amount, total_cost, profit }` |
| `GET /api/v1/reports/order-types` | Array of `{ order_type, completed_orders, canceled_orders, total_revenue, canceled_amount, average_order_value }` |
| `GET /api/v1/reports/customer-insights` | Array of `{ customer_id, customer_name, phone_number, order_count, total_spent, avg_order_value, loyalty_tier, points_balance }` |
| `GET /api/v1/reports/table-performance` | Array of `{ table_name, seat_count, order_count, total_revenue, avg_order_value }` |
| `GET /api/v1/reports/discount-tax` | Array of `{ period, invoice_count, gross_sales, total_discount, taxable_amount, total_tax, net_total, discount_rate_pct }` |
| `GET /api/v1/reports/staff-attendance` | Array of `{ employee_id, employee_name, position, monthly_salary, present_days, half_days, absent_days, total_records, attendance_rate_pct }` |
| `GET /api/v1/reports/inventory-stock` | Array of `{ inventory_id, item_name, purchase_unit, current_stock, min_threshold, reorder_quantity, alert_severity }` |
| `GET /api/v1/reports/purchases` | Array of `{ item_name, purchase_unit, total_qty, total_cost, period }` |
| `GET /api/v1/reports/expenditures` | Array of `{ category_name, type, total_amount, entry_count, period }` (`EXPENSE` \| `INCOME`) |
| `GET /api/v1/reports/stock-adjustments` | Array of `{ id, inventory_id, inventory_name, is_addition, adjusted_qty, previous_stock, new_stock, reason, created_date }` |
| `GET /api/v1/reports/demand-insights` | `{ expected_tomorrow_sales, predicted_tomorrow_orders, seven_day_projected_revenue, seven_day_projected_orders, growth_trend_percentage, has_sales_history, has_hourly_data, has_consumption_history, sales_forecast, weekday_patterns, hourly_demand, dish_forecasts, upcoming_reservations, depletion_forecasts, reorder_recommendations, combo_opportunities, bcg_highlights, brief_signals }` |

> **Companion & Staff Analytics Notes**:
> - In the Flutter client (`ReportsCubit`), `SalesDashboardView` concurrently hydrates companion `sales-trends` (daily), `top-selling-items` (`limit=5`), and `payment-modes`, while `ProfitLossView` concurrently hydrates daily `sales-trends` and `expenditures` for chart/table breakdowns (degrading gracefully if companion slices are empty).
> - `StaffReportSubScreen` merges `GET /api/v1/reports/staff-attendance` (counting half-days at `0.5` weight) with active `GET /api/v1/staff/leaves` entries (excluding rejected leaves) and computes role-level base payroll and headcount distributions from `monthly_salary` & `position`.

#### Screen 4.9.2a: `InsightsDashboardView` (Upgraded Demand Insights & Forecasting Contract)
- **Backend Flow** (`GET /api/v1/reports/demand-insights?from=&to=&forecast_days=7`):
  - Aggregate daily sales/orders (when `>= 14` days exist, compute damped weekday seasonality `0.55..1.75` and run deseasonalized Holt's linear trend with `alpha=0.35`, `beta=0.2`, 80% confidence interval `±1.28 * stdDev * sqrt(m) * factor`), hourly distribution (`peak` = `>= 75%` of max hourly orders), top-15 dish prep (60% recent 7d + 40% baseline daily average scaled by weekday factors), 7-day forward reservations grouped by `morning_guests` (`<12h`), `afternoon_guests` (`12..16h`), `evening_guests` (`>=17h`), waste-aware burn rate (`inventory_stock_adjustments` removal + waste keywords, `stock_thresholds` cost falling back to latest `purchase` unit price, urgent `<= 2.5d` or `<= 0`), co-ordered basket pairs (`pair_orders >= 2`, `LIMIT 12`, checking active `combos`/`combo_items` via `already_in_combo`), BCG items, and prioritized `brief_signals`.
  - **Client-Side Only**: Interactive **What-If Simulator** (`demandShiftPct` `-30..+50`, `bufferDays` `1..14` -> `targetCoverageDays = 4 + bufferDays`) and the native **"Ask AI Assistant"** brief handoff (`/ai-assistant` with `initialPrompt`) execute locally without backend calls.
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "01020304-0506-0708-090a-0b0c0d0e0f10",
    "timestamp": "2026-10-18T22:14:00Z",
    "message": "Demand insights generated successfully.",
    "data": {
      "expected_tomorrow_sales": 19240.00,
      "predicted_tomorrow_orders": 48,
      "seven_day_projected_revenue": 138500.00,
      "seven_day_projected_orders": 342,
      "growth_trend_percentage": 6.4,
      "has_sales_history": true,
      "has_hourly_data": true,
      "has_consumption_history": true,
      "sales_forecast": [
        { "date": "2026-10-19", "projected_revenue": 19240.00, "predicted_orders": 48, "lower_bound": 16800.00, "upper_bound": 21680.00, "day_of_week": 1, "seasonal_factor": 0.96 }
      ],
      "weekday_patterns": [
        { "weekday": 1, "average_sales": 17850.00, "average_orders": 44.5, "relative_index": 0.96 }
      ],
      "hourly_demand": [
        { "hour_of_day": 18, "order_count": 39, "total_sales": 14620.00, "is_peak_hour": true }
      ],
      "dish_forecasts": [
        { "item_id": 14, "item_name": "Cappuccino", "tomorrow_predicted_units": 34, "seven_day_predicted_units": 248, "recent_daily_average": 32.1, "trend_delta_pct": 8.4, "unit_margin": 125.00, "margin_percentage": 69.4, "category": "star" }
      ],
      "upcoming_reservations": [
        { "date_iso": "2026-10-19", "reservation_count": 4, "total_guests": 14, "morning_guests": 2, "afternoon_guests": 4, "evening_guests": 8 }
      ],
      "depletion_forecasts": [
        { "inventory_id": 4, "inventory_name": "Espresso Beans", "current_stock": 3.2, "unit": "kg", "daily_consumption_rate": 1.6, "estimated_days_remaining": 2.0, "is_urgent_reorder": true, "min_threshold": 5.0, "reorder_quantity": 20.0, "preferred_supplier": "Blue Tokai Wholesale", "estimated_unit_cost": 950.00, "waste_consumed_qty": 0.25, "has_consumption": true }
      ],
      "reorder_recommendations": [
        { "inventory_id": 4, "inventory_name": "Espresso Beans", "current_stock": 3.2, "min_threshold": 5.0, "reorder_quantity": 20.0, "unit": "kg", "daily_consumption_rate": 1.6, "estimated_days_remaining": 2.0, "suggested_reorder_qty": 20.0, "preferred_supplier": "Blue Tokai Wholesale", "estimated_unit_cost": 950.00, "estimated_total_cost": 19000.00, "urgency": "critical" }
      ],
      "combo_opportunities": [
        { "item_a_id": 14, "item_a_name": "Cappuccino", "item_b_id": 27, "item_b_name": "Butter Croissant", "co_order_count": 19, "support_pct": 24.5, "combined_unit_price": 340.00, "already_in_combo": false }
      ],
      "bcg_highlights": [
        { "item_id": 14, "name": "Cappuccino", "total_quantity_sold": 310, "total_revenue": 55800.00, "unit_margin": 125.00, "margin_percentage": 69.4, "category": "star" }
      ],
      "brief_signals": [
        { "type": "urgentReorderAction", "severity": "critical", "primary_text": "Espresso Beans", "secondary_text": "2.0d left", "numeric_value": 19000.00, "count_value": 1 }
      ]
    }
  }
  ```

#### Screen 4.9.3: Interactive Deep Drill-Downs (`ReportDrillDownModal` / Multi-Level Navigation)
- **User Action**: Manager taps any Business Pulse KPI tile, chart bar/point/slice, BCG item row, P&L metric, or `ReportDataTable` row to inspect underlying SQLite/PostgreSQL ledger records and cross-navigate deeper (e.g., `Category` $\rightarrow$ `Menu Item` or `Period` $\rightarrow$ `Customer` / `Receipt` / `Item`) with CSV/XLSX/PDF export support.
- **Backend Guardrails**:
  - Every detail ledger query must enforce hard bounds (`LIMIT 100` for invoices/orders/purchases/adjustments/vouchers, `LIMIT 50` for loyalty transactions, `LIMIT 15` for top/favorite items, `LIMIT 200` for attendance & leave logs).
  - For `/reports/drill-down/staff-shift`, execute an aggregate `attendance_summary` CTE across the full `[from, to]` window so `present_days`, `half_days`, `absent_days`, and `total_records` stay exact even when log rows are capped at `200`.

| Drill-Down Endpoint | Query Parameters | Bounded Ledger Response Data |
| :--- | :--- | :--- |
| `GET /api/v1/reports/drill-down/period-sales` | `from`, `to`, `kind` (`period` \| `paymentMode` \| `peakHour`), `period`, `format`, `payment_method`, `hour` | `total_invoices`, `gross_sales`, `total_discount`, `taxable_amount`, `total_tax`, `net_total`, `total_cost`, `invoices` (max 100), `top_items` (max 15), `payment_splits` |
| `GET /api/v1/reports/drill-down/category-items` | `from`, `to`, `category_name` | `category_name`, `total_quantity`, `total_revenue`, `total_cost`, `items` breakdown (max 100) |
| `GET /api/v1/reports/drill-down/menu-item` | `from`, `to`, `item_name` | `item_name`, `category_name`, `total_quantity`, `total_revenue`, `total_cost`, `invoice_count`, `recent_lines` (max 100 incl. direct checkout lines) |
| `GET /api/v1/reports/drill-down/order-channel` | `from`, `to`, `order_type` (`Dine-In` \| `Takeaway` \| `Delivery`) | `order_type`, `completed_orders`, `canceled_orders`, `total_revenue`, `canceled_amount`, `orders` (max 100), `top_items` (max 15) |
| `GET /api/v1/reports/drill-down/customer` | `from`, `to`, `customer_id` | `loyalty_tier`, `points_balance`, `lifetime_earned`, `lifetime_redeemed`, `all_time_spent`, `all_time_visits`, `period_orders`, `period_spent`, `invoices` (max 100), `favorite_items` (max 15), `loyalty_history` (max 50) |
| `GET /api/v1/reports/drill-down/table` | `from`, `to`, `table_name` | `table_name`, `seat_count`, `order_count`, `total_revenue`, `orders` (max 100), `top_items` (max 15) |
| `GET /api/v1/reports/drill-down/staff-shift` | `from`, `to`, `employee_id` | `employee_name`, `position`, `monthly_salary`, `joining_date`, `working_hours`, full-period `present_days`/`half_days`/`absent_days`/`total_records`, `attendance_logs` (max 200), `leaves` (max 200) |
| `GET /api/v1/reports/drill-down/inventory-ledger` | `from`, `to`, `inventory_id`, `item_name` | `current_stock`, `min_threshold`, `reorder_quantity`, `preferred_supplier`, `active_alerts_count`, `purchases` (max 100), `adjustments` (max 100) |
| `GET /api/v1/reports/drill-down/expenditure` | `from`, `to`, `category_name`, `type` (`EXPENSE` \| `INCOME`), `period`, `format` | `category_name`, `type_filter`, `period_label`, `vouchers` list (max 100) with `party_name`, `payment_method`, `reference_type`, `notes` |

---

### Module 4.10: Customer Relationship Management (`customer`)

#### Screen 4.10.1: `CustomerListScreen` (Search, Filter & Upsert Customer)
- **User Action**: Waiter/Cashier searches customer by phone number or opens Add Customer form.
- **Backend Flow**:
  1. Search `customers` table with fuzzy name or exact phone match.
  2. Compute total visits and outstanding balance.
- **Request**: `POST /api/v1/customers`
  - **Headers**: `X-Transaction-ID: 12345678-abcd-ef01-2345-6789abcdef01`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "name": "David Miller",
      "phone_number": "9822019283",
      "iso_code": "+91",
      "email": "david.miller@example.com"
    }
    ```
- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "12345678-abcd-ef01-2345-6789abcdef01",
    "timestamp": "2026-10-18T22:15:00Z",
    "message": "Customer saved successfully.",
    "data": {
      "id": 18,
      "hash_id": "99887766-5544-3322-1100-aabbccddeeff",
      "name": "David Miller",
      "phone_number": "9822019283"
    }
  }
  ```

---

### Module 4.11: Table Reservation & Seating Workflow (`reservation`)

#### Screen 4.11.1: `MainReservationScreen` / `AddEditReservationScreen`
- **Permissions**: Requires `tables:write` or `reservations:write` (default for `waiter`; `tables:read` also permitted on `GET`).
- **User Action**: Host creates booking or clicks **"Mark Customer Arrived / Seated"**.
- **Backend Flow**:
  1. Transaction begins (`BEGIN`).
  2. Verify table exists and has no booking conflict for the requested slot.
  3. Insert or update `reservations`.
  4. If marking seated, update `table_info.occupancy_status = 'reserved'` or `'occupied'`.
  5. Commit transaction (`COMMIT`).
- **Request**: `POST /api/v1/reservations`
  - **Headers**: `X-Transaction-ID: aabbccdd-1122-3344-5566-778899001122`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "customer_name": "Alice Johnson",
      "customer_mobile": "9876501234",
      "booking_date": "2026-10-19",
      "booking_time": "19:30:00",
      "nos_of_guests": 4,
      "table_id": 1,
      "remarks": "Window booth preferred"
    }
    ```
- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "aabbccdd-1122-3344-5566-778899001122",
    "timestamp": "2026-10-18T22:16:00Z",
    "message": "Reservation created successfully.",
    "data": {
      "id": 15,
      "hash_id": "55667788-9900-aabb-ccdd-eeff00112233",
      "customer_name": "Alice Johnson",
      "status": 1
    }
  }
  ```

---

### Module 4.12: Recipes & Kitchen Instruction Cards (`recipes`)

#### Screen 4.12.1: `AddEditRecipeScreen` / `RecipesInfoScreen`
- **User Action**: Head Chef saves preparation instructions, prep time, and ingredient list mapped to raw inventory items.
- **Backend Flow**:
  1. Transaction begins (`BEGIN`).
  2. Upsert record in `recipes`.
  3. Delete/re-insert ingredient linkages in `recipe_ingredients`.
  4. Commit transaction (`COMMIT`).
- **Request**: `POST /api/v1/recipes`
  - **Headers**: `X-Transaction-ID: 33445566-7788-99aa-bbcc-ddeeff001122`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "menu_item_id": 14,
      "variation_id": 22,
      "instructions": "Extract double shot espresso (18g). Steam 200ml milk to 65C microfoam. Pour tulip latte art.",
      "prep_time_minutes": 5,
      "ingredients": [
        { "inventory_id": 4, "quantity_required": 0.018, "unit": "kg" },
        { "inventory_id": 8, "quantity_required": 0.200, "unit": "liter" }
      ]
    }
    ```
- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "33445566-7788-99aa-bbcc-ddeeff001122",
    "timestamp": "2026-10-18T22:17:00Z",
    "message": "Recipe and ingredient specs saved successfully.",
    "data": {
      "id": 8,
      "menu_item_id": 14,
      "variation_id": 22,
      "prep_time_minutes": 5
    }
  }
  ```

---

### Module 4.13: Combo Meals & Value Bundles (`combo_engine`)

#### Screen 4.13.1: `ComboFormDialog` / `ComboReorderPage`
- **User Action**: Manager configures combo package pricing and reorders combo display sequence.
- **Backend Flow**:
  1. Transaction begins (`BEGIN`).
  2. Create combo record and combo items mapping.
  3. Commit transaction (`COMMIT`).
- **Request**: `PUT /api/v1/combos/reorder`
  - **Headers**: `X-Transaction-ID: 44556677-8899-aabb-ccdd-eeff00112233`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "orders": [
        { "id": 4, "sort_order_index": 1 },
        { "id": 1, "sort_order_index": 2 },
        { "id": 2, "sort_order_index": 3 }
      ]
    }
    ```
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "44556677-8899-aabb-ccdd-eeff00112233",
    "timestamp": "2026-10-18T22:18:00Z",
    "message": "Combo sort orders updated successfully.",
    "data": null
  }
  ```

---

### Module 4.14: Cash Flow & Daily Expenditures (`expenditure`)

#### Screen 4.14.1: `CashFlowScreen` (Record Store Expense / Miscellaneous Income)
- **Permissions**: Requires `staff:manage` or `expenditure:write`.
- **User Action**: Manager logs utility bills, grocery petty cash, or scrap sales.
- **Backend Flow**:
  1. Insert into `expenditures` table with `EXPENSE` or `INCOME` type.
  2. Maintain audit trail with current user ID.
- **Request**: `POST /api/v1/expenditures`
  - **Headers**: `X-Transaction-ID: 66778899-aabb-ccdd-eeff-001122334455`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "category_id": 2,
      "title": "Monthly Electricity Bill",
      "amount": 7450.00,
      "expenditure_type": "EXPENSE",
      "reference_type": "MANUAL",
      "date": "2026-10-18T14:00:00Z",
      "description": "Store electricity consumption for September"
    }
    ```
- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "66778899-aabb-ccdd-eeff-001122334455",
    "timestamp": "2026-10-18T22:19:00Z",
    "message": "Expenditure entry recorded successfully.",
    "data": {
      "id": 34,
      "title": "Monthly Electricity Bill",
      "amount": 7450.00,
      "expenditure_type": "EXPENSE"
    }
  }
  ```

---

### Module 4.15: Settings Screen & User Profile Mapping

#### Screen 3.10.1: `SettingsScreen` (Fetch App & User Profile Settings)
- **User Action**: User navigates to Settings screen.
- **Backend Flow**:
  1. Extract `user_id` from JWT context.
  2. Query `user_profiles` joined with `user_logins`.
  3. Query system-wide defaults from `app_settings`.
  4. Return consolidated user profile preferences, thermal printing configurations, and currency preferences.

- **Request**: `GET /api/v1/settings/profile`
  - **Headers**: 
    - `X-Transaction-ID: e1234567-89ab-cdef-0123-456789abcdef`
    - `Authorization: Bearer <JWT_ACCESS_TOKEN>`

- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "e1234567-89ab-cdef-0123-456789abcdef",
    "timestamp": "2026-10-18T22:25:00Z",
    "message": "User settings and profile loaded successfully.",
    "data": {
      "user": {
        "hash_id": "d8e3c114-1188-4db8-8d4e-1fc69c79e7c3",
        "first_name": "Mario",
        "last_name": "Rossi",
        "username": "chef_mario",
        "email": "mario@coozycafe.com",
        "phone_number": "9876543210",
        "iso_code": "+91",
        "role": "Chef"
      },
      "profile": {
        "avatar_url": "https://assets.coozythecafe.com/avatars/mario.png",
        "bio": "Head Chef & Kitchen Lead",
        "preferred_language": "en",
        "theme_mode": "dark"
      },
      "preferences": {
        "primary_currency": "₹",
        "secondary_currency": "€",
        "enable_secondary_currency": false,
        "auto_print_kitchen_slip": true,
        "auto_print_customer_receipt": false,
        "enable_detailed_item_remarks": true,
        "enable_qr_scanner_order_placement": true,
        "enable_checkout_tip": true,
        "enable_multi_tender_payment": true,
        "enable_split_bill": true,
        "navigate_to_menu_on_waitlist_seat": true
      }
    }
  }
  ```

---

#### Screen 3.10.2: `SettingsScreen` (Update Preferences & Theme Mode)
- **User Action**: User toggles **"Dark Theme"**, **"Auto-Print Kitchen Slip"**, **"Checkout Tip Box"**, **"Multi-Tender Payment"**, **"Split Bill"**, or **"Open Menu on Seat"**, or selects primary currency, then taps **"Save"**.
- **Backend Flow**:
  1. Validate payload fields.
  2. Upsert into `user_profiles` where `user_id = ctx.user_id`.
  3. Invalidate user session cache in Redis: `DEL cache:user:profile:<user_id>`.
  4. Return updated profile.

- **Request**: `PUT /api/v1/settings/profile`
  - **Headers**:
    - `X-Transaction-ID: f2345678-9abc-def0-1234-56789abcdef0`
    - `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "first_name": "Mario",
      "last_name": "Rossi",
      "preferred_language": "en",
      "theme_mode": "dark",
      "primary_currency": "₹",
      "secondary_currency": "$",
      "enable_secondary_currency": true,
      "auto_print_kitchen_slip": true,
      "auto_print_customer_receipt": true,
      "enable_detailed_item_remarks": true,
      "enable_qr_scanner_order_placement": true,
      "enable_checkout_tip": true,
      "enable_multi_tender_payment": true,
      "enable_split_bill": true,
      "navigate_to_menu_on_waitlist_seat": true
    }
    ```

- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "f2345678-9abc-def0-1234-56789abcdef0",
    "timestamp": "2026-10-18T22:26:00Z",
    "message": "User profile and preferences updated successfully.",
    "data": {
      "user_id": "d8e3c114-1188-4db8-8d4e-1fc69c79e7c3",
      "theme_mode": "dark",
      "primary_currency": "₹",
      "secondary_currency": "$",
      "enable_secondary_currency": true,
      "auto_print_kitchen_slip": true,
      "auto_print_customer_receipt": true,
      "enable_detailed_item_remarks": true,
      "enable_qr_scanner_order_placement": true,
      "enable_checkout_tip": true,
      "enable_multi_tender_payment": true,
      "enable_split_bill": true,
      "navigate_to_menu_on_waitlist_seat": true,
      "updated_at": "2026-10-18T22:26:00Z"
    }
  }
  ```

---

#### Screen 3.10.3: `ChangePasswordPage`
- **User Action**: User enters current password and new password, then taps **"Change Password"**.
- **Backend Flow**:
  1. Fetch existing `password_hash` from `user_logins`.
  2. Verify current password with `bcrypt.CompareHashAndPassword`.
  3. If invalid, return `422 Unprocessable Entity` with error code `INVALID_CURRENT_PASSWORD`.
  4. Hash new password with `bcrypt.GenerateFromPassword(cost = 12)`.
  5. Update `user_logins.password_hash`.
  6. Invalidate all active refresh tokens for the user in Redis.

- **Request**: `POST /api/v1/auth/change-password`
  - **Headers**:
    - `X-Transaction-ID: 78901234-5678-90ab-cdef-1234567890ab`
    - `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "current_password": "OldSecurePassword#2026",
      "new_password": "NewStrongPassword#2027",
      "confirm_password": "NewStrongPassword#2027"
    }
    ```

- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "78901234-5678-90ab-cdef-1234567890ab",
    "timestamp": "2026-10-18T22:27:00Z",
    "message": "Password updated successfully. Please re-login with your new password.",
    "data": null
  }
  ```

- **Error Response (`422 Unprocessable Entity`)**:
  ```json
  {
    "success": false,
    "transaction_id": "78901234-5678-90ab-cdef-1234567890ab",
    "timestamp": "2026-10-18T22:27:00Z",
    "error": {
      "code": "INVALID_CURRENT_PASSWORD",
      "message": "The current password provided does not match our records."
    }
  }
  ```

---

### Module 4.16: Daily Sold-Out Board (`sold_out_board`)

#### Screen 4.16.1: `SoldOutBoardPage` (Toggle Item / Variation Availability & Reset Day)
- **Permissions**: Requires `menu:write` or `sold_out:write` (default for `chef`; `menu:read` also permitted on `GET /sold-out-board`).
- **User Action**: Kitchen/floor manager marks an item or specific size variation as **Sold Out** (`is_today_available: false`) or taps **"Reset All Available"**.
- **Backend Flow**:
  1. Updating a parent item with `cascade_variations = true` updates both `menu_items.is_today_available` and all child `menu_item_variations.is_today_available`.
  2. Updating a single variation sets `menu_item_variations.is_today_available`, then recalculates parent `menu_items.is_today_available = any(sibling.is_today_available == true)`.
  3. Invalidate Redis menu catalog cache (`DEL cache:menu:all`).
- **Request**: `PATCH /api/v1/menu/items/{hash_id}/variations/{variation_hash_id}/availability`
  - **Headers**: `X-Transaction-ID: 12121212-3434-5656-7878-909090909090`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**: `{ "is_today_available": false }`
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "12121212-3434-5656-7878-909090909090",
    "timestamp": "2026-10-18T22:30:00Z",
    "message": "Variation availability updated.",
    "data": {
      "variation_id": 22,
      "menu_item_id": 14,
      "is_today_available": false,
      "parent_item_available": true
    }
  }
  ```

---

### Module 4.17: Walk-In Guest Waitlist & Quick Seating (`walk_in_waitlist`)

#### Screen 4.17.1: `WalkInWaitlistPage` (6-State Guest Lifecycle, Table Sync & Reassignment)
- **User Action**: Host adds a walk-in party (`POST /waitlist`), optionally notifies the party when their table is ready (`PATCH /waitlist/{hash_id}/status` with `"notified"`), seats them at a vacant table (`PATCH /waitlist/{hash_id}/seat`), optionally launches the table's POS menu when `navigate_to_menu_on_waitlist_seat` is enabled, reassigns tables (`Change Table`) or re-queues (`"waiting"`), and either frees the table manually (`"completed"`) or lets invoice settlement complete it automatically.
- **Backend Flow**:
  1. Insert row in `walk_in_waitlist` with `status = 'waiting'`, `joined_at = NOW()`.
  2. When notifying (`status = 'notified'`), update `status` and `modification_date = NOW()` while keeping the guest in the active waiting queue (`waiting` + `notified`).
  3. On `seat` action (initial seating or `Change Table` reassignment), transactionally verify table availability, set `status = 'seated'`, `assigned_table_id`, `assigned_table_name`, preserve existing `seated_at` if already `seated` (otherwise set `NOW()`), and reflect table occupancy in `GET /tables`.
  4. Transitioning back to `waiting` ("Re-queue") clears `assigned_table_id`, `assigned_table_name`, and `seated_at`. Transitioning to `completed` ("Free Table" or automatic hook inside `POST /invoices` when the table's order completes) releases the table and moves the entry to history.
  5. `DELETE /waitlist/history` deletes only finished history entries (`status NOT IN ('waiting', 'notified', 'seated')`).
- **Request (Seat / Reassign Table)**: `PATCH /api/v1/waitlist/{hash_id}/seat`
  - **Headers**: `X-Transaction-ID: 23232323-4545-6767-8989-010101010101`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "assigned_table_id": 3,
      "assigned_table_name": "T-03"
    }
    ```
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "23232323-4545-6767-8989-010101010101",
    "timestamp": "2026-10-18T22:35:00Z",
    "message": "Waitlist party seated successfully.",
    "data": {
      "hash_id": "88112233-4455-6677-8899-aabbccddeeff",
      "status": "seated",
      "assigned_table_id": 3,
      "assigned_table_name": "T-03",
      "seated_at": "2026-10-18T22:35:00Z"
    }
  }
  ```

- **Request (Notify Guest / Free Table / Re-queue)**: `PATCH /api/v1/waitlist/{hash_id}/status`
  - **Headers**: `X-Transaction-ID: 24242424-4545-6767-8989-010101010101`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "status": "notified"
    }
    ```
- **Success Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "transaction_id": "24242424-4545-6767-8989-010101010101",
    "timestamp": "2026-10-18T22:33:00Z",
    "message": "Waitlist entry status updated.",
    "data": {
      "hash_id": "88112233-4455-6677-8899-aabbccddeeff",
      "status": "notified",
      "modification_date": "2026-10-18T22:33:00Z"
    }
  }
  ```

---

### Module 4.18: Void, Cancel & Refund Audit Log (`void_refund_log`)

#### Screen 4.18.1: `VoidReasonDialog` & `VoidRefundLogPage` (Record & Query Audit Trail)
- **User Action**: Whenever staff voids a placed KOT item (`item_void`), cancels an order (`order_cancel`), voids/refunds an invoice (`invoice_void` / `refund`), or edits a settled bill (`invoice_edit`), they pick a `VoidReasonPreset` (`wrong_item_tapped`, `customer_changed_mind`, `too_long_wait`, `out_of_stock`, `quality_issue`, `kitchen_mistake`, `pricing_correction`, `other`) and submit.
- **Backend Flow**:
  1. Insert immutable audit record into `void_refund_logs` capturing affected quantity, financial amount, `reason_code`, `reason_label`, `custom_notes`, and `performed_by`.
  2. Query endpoint (`GET /void-refund-logs`) supports filtering by `event_type`, date range, and full-text search across `reason_label`, `item_name`, `table_name`, and `custom_notes`, returning aggregated `VoidRefundSummary` counts.
- **Request**: `POST /api/v1/void-refund-logs`
  - **Headers**: `X-Transaction-ID: 34343434-5656-7878-9090-121212121212`, `X-Idempotency-Key: void-log-order-482-item-2`, `Authorization: Bearer <JWT_ACCESS_TOKEN>`
  - **Body**:
    ```json
    {
      "event_type": "item_void",
      "reference_type": "order_item",
      "reference_id": 904,
      "order_id": 482,
      "table_name": "T-01",
      "item_name": "Club Sandwich",
      "quantity": 1,
      "amount_affected": 220.00,
      "reason_code": "customer_changed_mind",
      "reason_label": "Customer changed mind",
      "custom_notes": "Guest switched to paneer wrap",
      "performed_by": "Waiter John"
    }
    ```
- **Success Response (`201 Created`)**:
  ```json
  {
    "success": true,
    "transaction_id": "34343434-5656-7878-9090-121212121212",
    "timestamp": "2026-10-18T22:36:00Z",
    "message": "Void/refund audit entry logged.",
    "data": {
      "id": 19,
      "hash_id": "45454545-6767-8989-0101-232323232323",
      "event_type": "item_void",
      "amount_affected": 220.00,
      "created_at": "2026-10-18T22:36:00Z"
    }
  }
  ```

---

## 5. End-to-End Implementation Roadmap for Backend AI / Engineering

To build this Go backend systematically, execute according to the following phased milestones:

```mermaid
graph TD
    M1[Phase 1: Foundation & PostgreSQL DB Engine] --> M2[Phase 2: Auth, JWT & RBAC Engine]
    M2 --> M3[Phase 3: Catalog & Table Layout Engine]
    M3 --> M4[Phase 4: POS & Kitchen Display Engine + WebSockets]
    M4 --> M5[Phase 5: Checkout Calculation & Invoicing Engine]
    M5 --> M6[Phase 6: Inventory, Staff & Expenditure Engine]
    M6 --> M7[Phase 7: BI Analytics & Performance Hardening]
```

### Phase 1: Foundation, Infrastructure & PostgreSQL Schema
- [ ] Initialize Go 1.22+ module (`go mod init github.com/coozy/backend`).
- [ ] Set up Chi or Gin router with standard middleware:
  - Structured Logging (`uber-go/zap` or Go 1.21+ `log/slog`).
  - Correlation ID Middleware (`X-Transaction-ID` generator & logger injector).
  - Recovery middleware capturing panics into standard `500` JSON errors.
  - CORS middleware supporting Flutter Web, Desktop, and Mobile clients.
- [ ] Implement `golang-migrate` scripts for all 43 operational/server tables defined in Section 3 (including loyalty, combos, stock alerts, waitlist, void/refund logs, and sync queue; client-only AI tables `ai_chat_sessions` and `ai_chat_messages` stay strictly on-device).
- [ ] Establish connection pooling via `jackc/pgx/v5/pgxpool` with health checks (`/healthz`, `/readyz`).

### Phase 2: Authentication & RBAC Service
- [ ] Implement bcrypt / argon2id password hashing.
- [ ] Implement JWT token issuance and refresh rotation via Redis.
- [ ] Implement RBAC middleware enforcing all 8 roles (`SuperUser`, `Owner`, `Admin`, `Manager`, `Waiter`, `Cashier`, `Chef`, `Staff`) and 30 client permission scopes (`chef` + `sold_out:write`, `waiter` + `reservations:write`, owner/superuser-only `activity:delete`).

### Phase 3: Catalog, Sold-Out Board, Waitlist & Table Management
- [ ] Implement CRUD for Categories, Subcategories, Menu Items, Variations, and Combos.
- [ ] Implement Daily Sold-Out Board toggles (`menu_items` + `menu_item_variations`) and Walk-In Waitlist 6-state workflows (`waiting`, `notified`, `seated`, `completed`, `cancelled`, `no_show`), table reassignment, re-queueing, and automatic completion on order settlement.
- [ ] Implement Table Management and dynamic occupancy status resolution (combining open orders and seated waitlist parties).
- [ ] Add Redis caching for public menu catalog (`cache:menu:all`).

### Phase 4: Waiter POS & Kitchen Display System (KDS)
- [ ] Implement `POST /orders` with transactional customer creation and item validation.
- [ ] Implement Kitchen WebSocket Hub (`/api/v1/ws/kitchen`) using `gorilla/websocket`.
- [ ] Add Redis Pub/Sub topic `events:kitchen:orders` to enable horizontal scaling across multiple Go instances.
- [ ] Implement item state progression FSM (`pending` $\rightarrow$ `preparing` $\rightarrow$ `ready` $\rightarrow$ `served`) and immutable `void_refund_logs` auditing.

### Phase 5: Deterministic Checkout, Tipping, Split Bill & Invoicing
- [ ] Implement pure domain `CheckoutCalculator` (with tips) and `SplitBillCalculator` (`equal` & `byItems`) with unit test matrix.
- [ ] Implement `POST /invoices` supporting multi-tender payments, partial split-bill settlement (`pending_payment`), strict `SELECT ... FOR UPDATE` row locks, and idempotency protection (`X-Idempotency-Key`).
- [ ] Format thermal receipt data payload for direct client printer consumption.

### Phase 6: Inventory, Waste/Shelf Count, Staff & Expenditure Management
- [ ] Implement stock adjustments, categorized waste logging (`POST /inventory/waste`), and deadlock-free batch shelf counts (`POST /inventory/shelf-count`).
- [ ] Implement supplier purchase recording with automatic stock replenishment and threshold alerts (`stock_thresholds` / `stock_alerts`).
- [ ] Implement clock-in/out attendance tracking and leave management workflows.
- [ ] Implement expense and petty cash recording.

### Phase 7: Expanded BI Analytics, Deep Drill-Downs, Offline Sync & Production Deployment
- [ ] Implement optimized analytical SQL queries (with multi-source COGS/category CTE resolution supporting direct Checkout `order_item_id IS NULL` lines) covering all 21 `ReportType` dimensions (P&L, BCG Menu Engineering, Peak Hours, Customer Loyalty Insights, Table Performance, dual `top-selling-items` rankings, and upgraded AI Demand Insights with deseasonalized Holt-Winters, dish prep, 7-day reservation prep, waste-aware burn rate/reorders, combo pairs, and brief signals).
- [ ] Implement all 9 bounded ledger drill-down endpoints (`/api/v1/reports/drill-down/*`) with strict row caps (`LIMIT 100`/`200`) and full-period summary CTEs.
- [ ] Implement full snapshot hydration (`GET /sync/snapshot`), incremental delta pull (`GET /sync/pull?cursor=&entityType=`), offline mutation batching (`POST /sync/batch-mutations`), and chunked order/invoice/activity-log sync (`POST /sync/orders/batch`, `POST /sync/invoices/batch`, `POST /sync/activity-logs/batch`) returning per-mutation `{ processedMutationIds, failures }` acknowledgments across all 32 `SyncEntityType` keys and 6 operations (`CREATE`, `UPDATE`, `DELETE`, `REORDER`, `VOID`, `REFUND`), with structured `code`/`message` errors compatible with the client's Sync Conflict Center.
- [ ] Write integration test suites using `testcontainers-go` and real PostgreSQL.
- [ ] Dockerize the service with multi-stage build (`scratch` / `distroless` image ~20MB).
- [ ] Configure GitHub Actions CI/CD pipeline and Prometheus metrics endpoint (`/metrics`).

---

## 6. Comprehensive Development cURL Catalog by Package

Use the following cURL commands for development, manual testing, integration scripts, and smoke testing all packages in `lib/packages/`.

### 6.0 Global Environment Setup
```bash
export BASE_URL="http://localhost:8080/api/v1"
export TOKEN="YOUR_JWT_ACCESS_TOKEN"
export ADMIN_TOKEN="YOUR_ADMIN_JWT_TOKEN"
```

---

### Package 6.1: `auth` (Authentication & Access Control)

#### 6.1.1 Staff / User Login
```bash
curl -X POST "${BASE_URL}/auth/login" \
  -H "Content-Type: application/json" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "username": "chef_mario",
    "password": "SecurePassword#2026"
  }'
```

#### 6.1.2 Staff Registration (Admin Only)
```bash
curl -X POST "${BASE_URL}/auth/register" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${ADMIN_TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "first_name": "Sarah",
    "last_name": "Jenkins",
    "username": "sarah_cashier",
    "email": "sarah.j@coozycafe.com",
    "phone_number": "9876543210",
    "iso_code": "+91",
    "gender": "Female",
    "password": "TemporaryPassword#123",
    "role_id": 3
  }'
```

#### 6.1.3 Refresh Access Token
```bash
curl -X POST "${BASE_URL}/auth/refresh" \
  -H "Content-Type: application/json" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "refresh_token": "7a33ef92-74d1-4471-a477-96a84f3c7e3f"
  }'
```

#### 6.1.4 Change User Password
```bash
curl -X POST "${BASE_URL}/auth/change-password" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "current_password": "OldSecurePassword#2026",
    "new_password": "NewStrongPassword#2027",
    "confirm_password": "NewStrongPassword#2027"
  }'
```

---

### Package 6.2: `table_management` (Floor & Table Layout)

#### 6.2.1 Get All Tables & Live Occupancy
```bash
curl -X GET "${BASE_URL}/tables?active=true" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.2.2 Create Table
```bash
curl -X POST "${BASE_URL}/tables" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "table_no": "T-15",
    "table_label": "Rooftop Garden",
    "color_value": "#2196F3",
    "nos_of_chairs": 6,
    "sort_order_index": 15
  }'
```

#### 6.2.3 Update Table Information
```bash
curl -X PUT "${BASE_URL}/tables/b71944ee-5521-4bda-911e-28198f3cc019" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "table_no": "T-15-A",
    "table_label": "Rooftop VIP",
    "color_value": "#4CAF50",
    "nos_of_chairs": 8,
    "sort_order_index": 15,
    "is_active": true
  }'
```

#### 6.2.4 Delete / Deactivate Table
```bash
curl -X DELETE "${BASE_URL}/tables/b71944ee-5521-4bda-911e-28198f3cc019" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

---

### Package 6.3: `menu_category` & `menu_subcategory` (Categories & Subcategories)

#### 6.3.1 List Categories & Subcategories
```bash
curl -X GET "${BASE_URL}/menu/categories" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.3.2 Create Category
```bash
curl -X POST "${BASE_URL}/menu/categories" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "name": "Hot Beverages",
    "is_active": true
  }'
```

#### 6.3.3 Create Subcategory
```bash
curl -X POST "${BASE_URL}/menu/subcategories" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "category_id": 1,
    "name": "Artisanal Coffee",
    "is_active": true
  }'
```

---

### Package 6.4: `menu_item` (Menu Catalog & Variations)

#### 6.4.1 List Menu Items with Filters & Pagination
```bash
curl -X GET "${BASE_URL}/menu/items?category_id=1&is_available=true&page=1&limit=20" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.4.2 Create Menu Item with Variations
```bash
curl -X POST "${BASE_URL}/menu/items" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "name": "Cappuccino Royale",
    "description": "Double espresso with steamed velvet milk micro-foam",
    "food_type": "Vegetarian",
    "duration": 7,
    "duration_seconds": 30,
    "category_id": 1,
    "subcategory_id": 4,
    "is_today_available": true,
    "is_simple_variation": false,
    "quantity": "1",
    "purchase_unit": "Unit",
    "variations": [
      {
        "name": "Regular (250ml)",
        "quantity": "250",
        "purchase_unit": "Milliliter",
        "duration": 6,
        "duration_seconds": 15,
        "cost_price": 45.00,
        "selling_price": 140.00,
        "stock_quantity": 100,
        "sort_order_index": 1
      },
      {
        "name": "Grande (450ml)",
        "quantity": "450",
        "purchase_unit": "Milliliter",
        "duration": 7,
        "duration_seconds": 30,
        "cost_price": 65.00,
        "selling_price": 190.00,
        "stock_quantity": 100,
        "sort_order_index": 2
      }
    ]
  }'
```

#### 6.4.3 Toggle Item Daily Availability
```bash
curl -X PATCH "${BASE_URL}/menu/items/550e8400-e29b-41d4-a716-446655440000/availability" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "is_today_available": false
  }'
```

---

### Package 6.5: `customer` (Customer Records)

#### 6.5.1 Search Customers by Name / Phone
```bash
curl -X GET "${BASE_URL}/customers?search=9822019283" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.5.2 Create / Upsert Customer
```bash
curl -X POST "${BASE_URL}/customers" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "name": "David Miller",
    "phone_number": "9822019283",
    "iso_code": "+91",
    "email": "david.miller@example.com"
  }'
```

---

### Package 6.6: `reservation` (Table Reservations)

#### 6.6.1 List Reservations by Date & Status
```bash
curl -X GET "${BASE_URL}/reservations?date=2026-10-18&status=1" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.6.2 Create Table Reservation
```bash
curl -X POST "${BASE_URL}/reservations" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "customer_name": "Alice Johnson",
    "customer_mobile": "9876501234",
    "booking_date": "2026-10-19",
    "booking_time": "19:30:00",
    "nos_of_guests": 4,
    "table_id": 1,
    "remarks": "Window table requested"
  }'
```

#### 6.6.3 Update Reservation Status (0: Pending, 1: Confirmed, 2: Seated, 3: Completed, 4: Cancelled)
```bash
curl -X PATCH "${BASE_URL}/reservations/15/status" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "status": 2
  }'
```

---

### Package 6.7: `waiter_order_placement` & `order_management` (Orders & POS)

#### 6.7.1 Place New Dine-In / Takeaway Order
```bash
curl -X POST "${BASE_URL}/orders" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "table_info_id": 1,
    "order_type": "dine_in",
    "customer": {
      "name": "David Miller",
      "phone_number": "9822019283",
      "iso_code": "+91"
    },
    "items": [
      {
        "item_id": 14,
        "selected_variation_id": 22,
        "quantity": 2,
        "selling_price": 140.00,
        "cost_price": 45.00,
        "remarks": "Extra hot, oat milk please",
        "is_parcel": false
      },
      {
        "item_id": 9,
        "selected_variation_id": null,
        "quantity": 1,
        "selling_price": 220.00,
        "cost_price": 70.00,
        "remarks": "No onions",
        "is_parcel": true
      }
    ]
  }'
```

#### 6.7.2 Append Running Items to Existing Order (Running KOT)
```bash
curl -X POST "${BASE_URL}/orders/b3e02819-4a92-4f38-bc01-998811223344/items" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "items": [
      {
        "item_id": 10,
        "quantity": 1,
        "selling_price": 150.00,
        "cost_price": 40.00,
        "remarks": "Mild spice"
      }
    ]
  }'
```

#### 6.7.3 List Active Orders
```bash
curl -X GET "${BASE_URL}/orders?status=placed,inProgress,ready" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

---

### Package 6.8: `kitchen_management` (KDS Real-Time Dispatch)

#### 6.8.1 Kitchen WebSocket Connection
```bash
websocat "ws://localhost:8080/api/v1/ws/kitchen?token=${TOKEN}"
```

#### 6.8.2 Chef Starts Cooking / Prepares Item
```bash
curl -X PATCH "${BASE_URL}/kitchen/items/1042/status" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "status": "preparing"
  }'
```

#### 6.8.3 Mark Item Ready / Served
```bash
curl -X PATCH "${BASE_URL}/kitchen/items/1042/status" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "status": "ready"
  }'
```

---

### Package 6.9: `checkout` & `invoice_management` (Billing & Invoicing)

#### 6.9.1 Compute Deterministic Bill Calculation (Tax, Discounts, Round-Off)
```bash
curl -X POST "${BASE_URL}/checkout/calculate" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "cart_items": [
      {
        "name": "Cappuccino Royale",
        "quantity": 2,
        "selling_price": 140.00
      },
      {
        "name": "Club Sandwich",
        "quantity": 1,
        "selling_price": 220.00
      }
    ],
    "applied_discounts": [
      {
        "name": "Happy Hour 10%",
        "value": 10.00,
        "is_percentage": true
      }
    ],
    "applied_taxes": [
      {
        "name": "CGST 2.5%",
        "rate_percent": 2.5
      },
      {
        "name": "SGST 2.5%",
        "rate_percent": 2.5
      }
    ],
    "applied_other_charges": [
      {
        "name": "Packaging Fee",
        "value": 15.00,
        "is_percentage": false
      }
    ],
    "tip_amount": 0.00,
    "tip_percentage": 10.0,
    "is_round_off_enabled": true
  }'
```

#### 6.9.2 Preview Split Bill Allocation (Equal / By Items)
```bash
curl -X POST "${BASE_URL}/checkout/split-bill/preview" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "mode": "equal",
    "guest_count": 3,
    "summary": { "subtotal": 500.00, "grand_total": 536.00 }
  }'
```

#### 6.9.3 Final Multi-Tender Invoice Creation & Order Settlement
```bash
curl -X POST "${BASE_URL}/invoices" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "order_id": 482,
    "customer_id": 18,
    "payment_mode_id": 1,
    "tax_percentage": 5.0,
    "taxable_amount": 450.00,
    "tax_cost": 22.50,
    "discount_type": 0,
    "discount_amount": 50.00,
    "total_cost": 500.00,
    "net_payment_amount": 536.00,
    "record_amount_paid": 536.00,
    "tip_amount": 48.75,
    "tip_percentage": 10.0,
    "cash_received": 300.00,
    "change_amount": 0.00,
    "transactions": [
      {
        "payment_mode_id": 1,
        "payment_method_name": "Cash",
        "amount": 300.00,
        "transaction_reference": "Tendered: 300.0, Change: 0.0"
      },
      {
        "payment_mode_id": 2,
        "payment_method_name": "UPI",
        "amount": 236.00,
        "transaction_reference": "GPay #8841"
      }
    ]
  }'
```

#### 6.9.4 Retrieve Invoice Details
```bash
curl -X GET "${BASE_URL}/invoices/a1b2c3d4-e5f6-7890-abcd-ef1234567890" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

---

### Package 6.10: `inventory`, `inventory_intelligence` & `waste_and_shelf` (Stock, Waste & Shelf Counts)

#### 6.10.1 List Inventory Balances
```bash
curl -X GET "${BASE_URL}/inventory?low_stock_only=false" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.10.2 Create / Update Inventory Material
```bash
curl -X POST "${BASE_URL}/inventory" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "name": "Arabica Coffee Beans",
    "unit": "kg",
    "current_stock": 25.000,
    "minimum_stock_threshold": 5.000,
    "cost_per_unit": 650.00
  }'
```

#### 6.10.3 Adjust Stock (Add / Remove)
```bash
curl -X POST "${BASE_URL}/inventory/adjust" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "inventory_id": 4,
    "adjustment_type": "remove",
    "adjusted_qty": 2.500,
    "reason": "Spilled / Damaged package during storage"
  }'
```

#### 6.10.4 Log Categorized Food Waste (`waste_and_shelf`)
```bash
curl -X POST "${BASE_URL}/inventory/waste" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "inventory_id": 8,
    "wasted_qty": 1.500,
    "reason_code": "expired",
    "note": "Opened milk carton past shelf life"
  }'
```

#### 6.10.5 Submit End-of-Day Batch Shelf Count (`waste_and_shelf`)
```bash
curl -X POST "${BASE_URL}/inventory/shelf-count" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "reason": "Shelf Count: Closing Night Shift",
    "counts": [
      { "inventory_id": 4, "counted_stock": 21.750 },
      { "inventory_id": 8, "counted_stock": 14.000 }
    ]
  }'
```

---

### Package 6.11: `purchase` (Supplier Purchases)

#### 6.11.1 List Vendor Invoices
```bash
curl -X GET "${BASE_URL}/purchases?page=1&limit=20" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.11.2 Record Vendor Purchase
```bash
curl -X POST "${BASE_URL}/purchases" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "vendor_name": "Metro Cash & Carry",
    "bill_number": "METRO-INV-9921",
    "purchase_date": "2026-10-18T10:00:00Z",
    "total_amount": 12500.00,
    "items": [
      {
        "inventory_id": 4,
        "quantity": 10.0,
        "rate": 600.0,
        "total": 6000.0
      }
    ]
  }'
```

---

### Package 6.12: `staff_management` (Employees, Attendance & Leaves)

#### 6.12.1 List Employees
```bash
curl -X GET "${BASE_URL}/staff/employees" \
  -H "Authorization: Bearer ${ADMIN_TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.12.2 Staff Check-In
```bash
curl -X POST "${BASE_URL}/attendance/check-in" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "employee_id": 7
  }'
```

#### 6.12.3 Staff Check-Out
```bash
curl -X POST "${BASE_URL}/attendance/check-out" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "employee_id": 7
  }'
```

#### 6.12.4 Apply Leave
```bash
curl -X POST "${BASE_URL}/staff/leaves" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "employee_id": 7,
    "start_date": "2026-10-25",
    "end_date": "2026-10-27",
    "reason": "Personal medical leave"
  }'
```

---

### Package 6.13: `expenditure` (Expenses & Petty Cash)

#### 6.13.1 List Expense Categories
```bash
curl -X GET "${BASE_URL}/expenditures/categories" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.13.2 Record Expense
```bash
curl -X POST "${BASE_URL}/expenditures" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "category_id": 2,
    "title": "Monthly Electricity Bill",
    "amount": 7450.00,
    "expenditure_type": "EXPENSE",
    "reference_type": "MANUAL",
    "date": "2026-10-18T14:00:00Z",
    "description": "Store electricity consumption for September"
  }'
```

---

### Package 6.14: `recipes` (Recipe Ingredients & Instructions)

#### 6.14.1 Get Item Recipe
```bash
curl -X GET "${BASE_URL}/recipes?menu_item_id=14" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.14.2 Create / Update Recipe with Inventory Link
```bash
curl -X POST "${BASE_URL}/recipes" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "menu_item_id": 14,
    "variation_id": 22,
    "instructions": "Extract double shot espresso (18g). Steam 200ml milk to 65C microfoam. Pour with tulip latte art.",
    "prep_time_minutes": 5,
    "ingredients": [
      {
        "inventory_id": 4,
        "quantity_required": 0.018,
        "unit": "kg"
      },
      {
        "inventory_id": 8,
        "quantity_required": 0.200,
        "unit": "liter"
      }
    ]
  }'
```

---

### Package 6.15: `reports` (Business Intelligence & Analytics)

#### 6.15.1 Sales Trends Report (Daily / Weekly / Monthly / Yearly)
```bash
curl -X GET "${BASE_URL}/reports/sales-trends?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&format=daily" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.15.2 Top Selling Items Report (`TopSellingItemsAnalytics`)
```bash
curl -X GET "${BASE_URL}/reports/top-selling-items?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&limit=15" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.15.3 Payment Modes Breakdown Report
```bash
curl -X GET "${BASE_URL}/reports/payment-modes?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.15.4 Business Overview KPIs (Today vs Yesterday)
```bash
curl -X GET "${BASE_URL}/reports/business-overview?today_start=2026-10-18T00:00:00Z&today_end=2026-10-18T23:59:59Z&yesterday_start=2026-10-17T00:00:00Z&yesterday_end=2026-10-17T23:59:59Z" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.15.5 Profit & Loss, Menu Engineering & Peak Hours
```bash
curl -X GET "${BASE_URL}/reports/profit-loss?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

curl -X GET "${BASE_URL}/reports/menu-engineering?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

curl -X GET "${BASE_URL}/reports/peak-hours?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.15.6 Category, Order Type, Customer Loyalty, Table, Tax, Staff & Operations Reports
```bash
curl -X GET "${BASE_URL}/reports/category-sales?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

curl -X GET "${BASE_URL}/reports/customer-insights?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

curl -X GET "${BASE_URL}/reports/staff-attendance?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

curl -X GET "${BASE_URL}/reports/demand-insights?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&forecast_days=7" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.15.7 Interactive Report Drill-Down Ledgers
```bash
# Period / Payment Mode / Peak Hour Sales Drill-Down
curl -X GET "${BASE_URL}/reports/drill-down/period-sales?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&kind=period&period=2026-10-18&format=daily" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

# Menu Item Invoice Line Ledger
curl -X GET "${BASE_URL}/reports/drill-down/menu-item?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&item_name=Cappuccino" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

# Customer Loyalty & Purchase History Drill-Down
curl -X GET "${BASE_URL}/reports/drill-down/customer?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&customer_id=12" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

# Staff Shift & Leave Ledger Drill-Down
curl -X GET "${BASE_URL}/reports/drill-down/staff-shift?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&employee_id=5" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

# Inventory Stock, Purchase & Adjustment Ledger Drill-Down
curl -X GET "${BASE_URL}/reports/drill-down/inventory-ledger?from=2026-10-01T00:00:00Z&to=2026-10-18T23:59:59Z&item_name=Espresso%20Beans" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

---

### Package 6.16: `settings` & `business_profile` (Settings & Preferences)

#### 6.16.1 Fetch User Profile & Preferences
```bash
curl -X GET "${BASE_URL}/settings/profile" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.16.2 Update User Profile & Preferences
```bash
curl -X PUT "${BASE_URL}/settings/profile" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "first_name": "Mario",
    "last_name": "Rossi",
    "preferred_language": "en",
    "theme_mode": "dark",
    "primary_currency": "₹",
    "secondary_currency": "$",
    "enable_secondary_currency": true,
    "auto_print_kitchen_slip": true,
    "auto_print_customer_receipt": true,
    "enable_detailed_item_remarks": true,
    "enable_qr_scanner_order_placement": true,
    "enable_checkout_tip": true,
    "enable_multi_tender_payment": true,
    "enable_split_bill": true,
    "navigate_to_menu_on_waitlist_seat": true
  }'
```

#### 6.16.3 Get Business Cafe Profile
```bash
curl -X GET "${BASE_URL}/settings/business-profile" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.16.4 Update Business Cafe Profile
```bash
curl -X PUT "${BASE_URL}/settings/business-profile" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${ADMIN_TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "cafe_name": "Coozy The Cafe",
    "address_line1": "123 Coffee Boulevard",
    "city": "Mumbai",
    "state": "Maharashtra",
    "pincode": "400001",
    "phone": "+91 9876543210",
    "gst_number": "27AAAAA0000A1Z5",
    "fssai_license": "11521000000000"
  }'
```

---

### Package 6.17: `synchronise` (Offline / Online Edge Sync)

#### 6.17.1 Pull Full Multi-Table Snapshot (32 Entity Types)
```bash
curl -X GET "${BASE_URL}/sync/snapshot" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.17.2 Push Offline Mutation Batch (`SyncBatchMutationsRequest`)
```bash
curl -X POST "${BASE_URL}/sync/batch-mutations" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "cafeId": "cafe-001",
    "deviceId": "pos-tablet-01",
    "batchId": "batch-20261213-001",
    "clientTimestamp": "2026-12-13T15:00:00Z",
    "mutations": [
      {
        "id": 101,
        "entityType": "walk_in_waitlist",
        "operation": "CREATE",
        "recordHashId": "88112233-4455-6677-8899-aabbccddeeff",
        "payload": { "guestName": "Alex", "partySize": 3, "status": "waiting" }
      }
    ]
  }'
```

#### 6.17.3 Push Chunked Orders & Invoices Batches (`SyncChunkedOrdersRequest` / `SyncChunkedInvoicesRequest`)
```bash
curl -X POST "${BASE_URL}/sync/orders/batch" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "cafeId": "cafe-001",
    "deviceId": "pos-tablet-01",
    "batchSessionId": "sess-9988",
    "chunkIndex": 0,
    "totalChunks": 1,
    "batchSize": 20,
    "isLastBatch": true,
    "mutationIds": [101, 102],
    "orders": []
  }'

curl -X POST "${BASE_URL}/sync/invoices/batch" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "cafeId": "cafe-001",
    "deviceId": "pos-tablet-01",
    "batchSessionId": "sess-9989",
    "chunkIndex": 0,
    "totalChunks": 1,
    "batchSize": 20,
    "isLastBatch": true,
    "mutationIds": [201],
    "invoices": []
  }'

curl -X POST "${BASE_URL}/sync/activity-logs/batch" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "cafeId": "cafe-001",
    "deviceId": "pos-tablet-01",
    "batchSessionId": "sess-9990",
    "chunkIndex": 1,
    "totalChunks": 1,
    "batchSize": 20,
    "isLastBatch": true,
    "mutationIds": [301],
    "activityLogs": []
  }'
```

#### 6.17.4 Pull Delta Changes Since Cursor
```bash
curl -X GET "${BASE_URL}/sync/pull?cursor=2026-10-18T20:00:00Z&entityType=orders" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.17.5 Push Client Mutation Batch (Legacy Delta Endpoint)
```bash
curl -X POST "${BASE_URL}/sync/push" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "device_id": "pos-tablet-01",
    "mutations": [
      {
        "table": "orders",
        "action": "INSERT",
        "hash_id": "b3e02819-4a92-4f38-bc01-998811223344",
        "data": { "table_info_id": 1, "order_type": "dine_in" },
        "created_at": "2026-10-18T22:07:00Z"
      }
    ]
  }'
```

---

### Package 6.18: Reordering Operations (UI Display Sequences & Inventory Auto-Reorder)

In Coozy The Cafe, **Reordering** encompasses two key areas:
1. **Catalog & Floor Reordering (Sort Order Indices)**: Reordering display sequences of Tables, Menu Categories, Menu Items, Variations, and Combos (`PUT/PATCH .../reorder`).
2. **Inventory Intelligence & Stock Reordering**: Triggering automatic or manual purchase orders when raw materials drop below threshold limits.

#### 6.18.1 Reorder Tables Floor Sequence (`table_management`)
```bash
curl -X PUT "${BASE_URL}/tables/reorder" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "orders": [
      { "id": 1, "sort_order_index": 1 },
      { "id": 5, "sort_order_index": 2 },
      { "id": 2, "sort_order_index": 3 },
      { "id": 15, "sort_order_index": 4 }
    ]
  }'
```

#### 6.18.2 Reorder Menu Categories (`menu_category`)
```bash
curl -X PUT "${BASE_URL}/menu/categories/reorder" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "orders": [
      { "id": 3, "sort_order_index": 1 },
      { "id": 1, "sort_order_index": 2 },
      { "id": 2, "sort_order_index": 3 }
    ]
  }'
```

#### 6.18.3 Reorder Menu Items (`menu_item`)
```bash
curl -X PUT "${BASE_URL}/menu/items/reorder" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "category_id": 1,
    "orders": [
      { "id": 14, "sort_order_index": 1 },
      { "id": 9, "sort_order_index": 2 },
      { "id": 25, "sort_order_index": 3 }
    ]
  }'
```

#### 6.18.4 Reorder Menu Item Variations (`menu_item`)
```bash
curl -X PUT "${BASE_URL}/menu/items/14/variations/reorder" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "orders": [
      { "id": 22, "sort_order_index": 1 },
      { "id": 23, "sort_order_index": 2 }
    ]
  }'
```

#### 6.18.5 Reorder Combos (`combo_engine`)
```bash
curl -X PUT "${BASE_URL}/combos/reorder" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "orders": [
      { "id": 4, "sort_order_index": 1 },
      { "id": 1, "sort_order_index": 2 },
      { "id": 2, "sort_order_index": 3 }
    ]
  }'
```

#### 6.18.6 Inventory Auto-Reorder Suggestions (`inventory_intelligence`)
Fetch all inventory items currently depleted below `minimum_stock_threshold` that require reordering:
```bash
curl -X GET "${BASE_URL}/inventory/reorder-suggestions" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.18.7 Execute Stock Reorder / Create Purchase Order from Alert
```bash
curl -X POST "${BASE_URL}/inventory/reorder" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "inventory_id": 4,
    "supplier_name": "Metro Cash & Carry",
    "reorder_quantity": 25.0,
    "unit_price": 650.00,
    "notes": "Triggered by stock threshold alert"
  }'
```

#### 6.18.8 Reorder Customer Previous Order / Repeat Order (`order_management`)
Quickly clone an existing past order into a new active order for repeat customer visits:
```bash
curl -X POST "${BASE_URL}/orders/reorder" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "previous_order_hash_id": "b3e02819-4a92-4f38-bc01-998811223344",
    "new_table_info_id": 2,
    "order_type": "dine_in"
  }'
```

---

### Package 6.19: `sold_out_board` (Daily Item & Variation Availability)

#### 6.19.1 Fetch Sold-Out Board Catalog & Category Counts
```bash
curl -X GET "${BASE_URL}/sold-out-board" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

#### 6.19.2 Toggle Variation Availability & Reset All Available
```bash
curl -X PATCH "${BASE_URL}/menu/items/14/variations/22/availability" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{ "is_today_available": false }'

curl -X POST "${BASE_URL}/sold-out-board/reset-all" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

---

### Package 6.20: `walk_in_waitlist` (Guest Queue & Table Seating)

#### 6.20.1 Add Walk-In Party, Notify, Seat & Free Table / Clear History
```bash
# List active waiting parties (includes 'waiting' and 'notified')
curl -X GET "${BASE_URL}/waitlist?status=waiting" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

# Add guest to walk-in waitlist
curl -X POST "${BASE_URL}/waitlist" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "guest_name": "Elena Vance",
    "party_size": 3,
    "phone_number": "9876543210",
    "seating_preference": "window",
    "notes": "Birthday dessert later"
  }'

# Notify guest that table is ready ('notified')
curl -X PATCH "${BASE_URL}/waitlist/88112233-4455-6677-8899-aabbccddeeff/status" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{ "status": "notified" }'

# Seat guest at vacant table (or reassign via Change Table)
curl -X PATCH "${BASE_URL}/waitlist/88112233-4455-6677-8899-aabbccddeeff/seat" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{
    "assigned_table_id": 3,
    "assigned_table_name": "T-03"
  }'

# Free table / mark seated party completed
curl -X PATCH "${BASE_URL}/waitlist/88112233-4455-6677-8899-aabbccddeeff/status" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{ "status": "completed" }'

# Clear past finished entries ('completed', 'cancelled', 'no_show')
curl -X DELETE "${BASE_URL}/waitlist/history" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

---

### Package 6.21: `void_refund_log` (Void, Cancel & Refund Audit Trail)

#### 6.21.1 List & Log Void/Refund Audit Entries
```bash
curl -X GET "${BASE_URL}/void-refund-logs?event_type=item_void" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

curl -X POST "${BASE_URL}/void-refund-logs" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -H "X-Idempotency-Key: $(uuidgen)" \
  -d '{
    "event_type": "item_void",
    "reference_type": "order_item",
    "reference_id": 904,
    "order_id": 482,
    "table_name": "T-01",
    "item_name": "Club Sandwich",
    "quantity": 1,
    "amount_affected": 220.00,
    "reason_code": "customer_changed_mind",
    "reason_label": "Customer changed mind",
    "performed_by": "Waiter John"
  }'
```

---

### Package 6.22: `activity_tracking` & `rbac_management` (Audit Timeline & 30-Scope RBAC)

#### 6.22.1 Query, Ingest & Purge Tier-Scoped User Activity Logs
```bash
# List paginated tier-scoped logs
curl -X GET "${BASE_URL}/activity-logs?direction=all&limit=50&offset=0" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

# Purge logs before a day key (Owner / SuperUser / activity:delete only)
curl -X POST "${BASE_URL}/activity-logs/purge" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)" \
  -d '{ "before_day_key": "2026-01-01" }'
```

#### 6.22.2 List Roles, Permissions & Update Direct User Permissions
```bash
curl -X GET "${BASE_URL}/admin/roles" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"

curl -X GET "${BASE_URL}/admin/permissions" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "X-Transaction-ID: $(uuidgen)"
```

---

## 7. Comprehensive Cyber Security, Anti-Hacking & Threat Hardening

To protect customer financial records, POS terminals, staff credentials, and inventory integrity from threat actors, rogue insiders, and automated attack bots, the Go backend must enforce the following zero-trust cybersecurity defenses.

---

### 7.1 Threat Vector & Defense Matrix

| Attack Vector | Vulnerability / Threat Scenario | Mandatory Defense Architecture |
| :--- | :--- | :--- |
| **SQL Injection (SQLi)** | Rogue payloads in search fields, table names, or JSON attributes. | Strictly parameterized queries via `pgx` / `sqlc`. Zero string concatenation (`fmt.Sprintf` forbidden in SQL). Native PostgreSQL cast typing. |
| **Broken Object Level Auth (BOLA / IDOR)** | Waiter accesses invoices or order receipts belonging to other tables or branches. | Tenant & scope isolation in query WHERE clauses. Hash UUIDs (`hash_id`) for all client-facing references instead of auto-incrementing serial IDs (`id`). |
| **Credential Stuffing & Brute-Force** | Automated login attacks on `/auth/login`. | Redis Sliding-Window Rate Limiting (5 failed attempts per 15 mins locks account / IP). Argon2id or bcrypt cost 12. Constant-time string comparisons. |
| **Race Conditions & Double Spending** | Concurrent `POST /invoices` or double order submissions. | Distributed Redis locks or PostgreSQL pessimistic locking (`SELECT ... FOR UPDATE`). Strict `X-Idempotency-Key` unique cache verification. |
| **Cross-Site Scripting (XSS)** | Injection via customer names, dish remarks, or receipts. | Context-aware HTML sanitization (`microcosm-cc/bluemonday`), JSON strict decoding (`DisallowUnknownFields`), and `Content-Security-Policy` headers. |
| **WebSocket Hijacking (CSWSH)** | Unauthenticated sockets listening to KDS kitchen orders. | WebSocket handshake origin validation (`CheckOrigin`) + short-lived signed ephemeral token query validation on connect (`/ws/kitchen?token=...`). |
| **DDoS & Resource Exhaustion** | Flooding heavy reports `/reports/sales-trends` or huge payload uploads. | `http.MaxBytesReader` body limit (1MB max for JSON, 5MB for images), reverse-proxy rate limiting, and aggressive SQL statement timeouts (`SET statement_timeout = '5s'`). |
| **JWT Tampering & Replay** | Replaying stolen access tokens or tampering algorithm (`none`). | HMAC-SHA256 (`HS256`) or asymmetric `Ed25519` with verified `iss`, `aud`, and short expiration (15m max). Redis token blacklist on logout / password change. |
| **Data Leakage in Errors** | Exposing stack traces, SQL syntax errors, or DB usernames in 500s. | Opaque production error responses. Internal error details mapped to unique `X-Transaction-ID` logged securely to private centralized logs (Zap/Slog). |

---

### 7.2 Security Middleware Pipeline Architecture

Every incoming HTTP request must pass through this security chain before hitting domain handlers:

```mermaid
graph LR
    Req[Incoming HTTP Request] --> TLS[TLS 1.3 Termination]
    TLS --> SecHeaders[Security Headers Middleware]
    SecHeaders --> RateLimit[Redis Token Bucket Rate Limiter]
    RateLimit --> BodyLimit[MaxBytesReader 1MB Limit]
    BodyLimit --> Idempotency[Idempotency Key Verifier]
    Idempotency --> JWTAuth[JWT & Session Validator]
    JWTAuth --> RBAC[Role & Permission Guard]
    RBAC --> Handler[Domain Logic Handler]
```

#### 1. Mandatory HTTP Security Headers
The server must attach the following headers to every response:
```http
X-Content-Type-Options: nosniff
X-Frame-Options: DENY
X-XSS-Protection: 1; mode=block
Content-Security-Policy: default-src 'self'; frame-ancestors 'none';
Strict-Transport-Security: max-age=63072000; includeSubDomains; preload
Referrer-Policy: strict-origin-when-cross-origin
Permissions-Policy: geolocation=(), camera=(), microphone=()
```

#### 2. Redis-Backed Sliding Window Rate Limiting
Rate limits must be segregated by endpoint risk profile:
- **Public Auth (`POST /auth/login`, `POST /auth/register`)**: **5 requests / minute per IP**. Exceeding returns `429 Too Many Requests` with `Retry-After` header.
- **Financial Mutations (`POST /invoices`, `POST /orders`)**: **30 requests / minute per terminal**.
- **Standard Read APIs (`GET /tables`, `GET /menu/items`)**: **120 requests / minute per user token**.

#### 3. Idempotency Key Replay Protection
For financial and inventory mutations (`POST /invoices`, `POST /orders`, `POST /inventory/adjust`, `POST /inventory/waste`, `POST /inventory/shelf-count`, `POST /void-refund-logs`):
1. Client generates UUIDv4 `X-Idempotency-Key`.
2. Backend checks Redis key `idempotency:<key>` using `SETNX` with a 24-hour TTL.
3. If the key exists:
   - If status is `PROCESSING`, return `409 Conflict` (`IDEMPOTENCY_IN_PROGRESS`).
   - If status is `COMPLETED`, return the cached JSON response directly without re-executing.
4. Prevents double-charging, duplicate invoices, and double kitchen orders from flaky network retries.

#### 4. Defensive Password & Session Management
- **Password Hashing**: `bcrypt` cost factor $\ge 12$ or `argon2id` (time: 1, memory: 64MB, threads: 4).
- **Session Termination / Kill-Switch**: When a user changes their password or an administrator deactivates an employee account (`is_active = false`), the backend must immediately push the user ID to the Redis token blacklist (`blacklist:user:<id>`) with TTL = JWT expiration time. This instantly invalidates all active sessions on waiter tablets, KDS screens, and POS kiosks.

#### 5. Database Row-Level Concurrency & Pessimistic Locks
- For inventory adjustments, batch shelf counts, and final checkout settlements, never perform `read-then-write` without database transactions and row locks (for multi-item shelf counts, lock rows ordered by `id ASC` to avoid deadlocks):
  ```sql
  -- Prevents inventory negative balance race conditions:
  BEGIN;
  SELECT current_stock FROM inventory WHERE id = $1 FOR UPDATE;
  -- verify stock >= requested_quantity
  UPDATE inventory SET current_stock = current_stock - $2 WHERE id = $1;
  COMMIT;
  ```

---

### 7.3 Client Trust Boundaries, LAN P2P Sync & Security Alignment

The Flutter POS client enforces strict trust-boundary defenses that the Go backend and local P2P hub must mirror to maintain end-to-end integrity:

1. **Auth, Role Resolution & OTP/Reset Challenge Hardening**:
   - Roles are resolved exclusively from persisted DB role records (`roles` / `role_permissions`) and signed JWT claims — **never** inferred from email patterns or client-supplied role flags.
   - Password reset challenges and one-time passcodes (`OtpChallengeVerifier`) enforce email binding, constant-time equality verification, short TTLs (`15 min` reset / `5 min` OTP), attempt lockouts (max `5` failed attempts), and single-use consumption.
   - Offline/client credential storage uses salted **PBKDF2-HMAC-SHA256** (`100,000` iterations via WebCrypto `SubtleCrypto` on Web or background isolates on native), while the Go backend enforces `bcrypt` (>= 12) or `argon2id`.

2. **Local Wi-Fi P2P Hub Security (`LocalP2pSyncService`)**:
   - Every WebSocket upgrade to the POS Hub requires constant-time verification of the `x-coozy-sync-token` pairing header (`pairingSecret` stored in `FlutterSecureStorage`, excluded from plain `SharedPreferences` config).
   - Host/port validation permits only private RFC1918, link-local (`169.254.0.0/16`), or loopback IPv4 hosts on unprivileged ports (`1024..65535`); UDP discovery beacons (`COOZY_HUB:<IP>:<PORT>`) must match the packet sender's source IP.
   - Strict resource caps and schema sanitization reject frames > 256 KB, cap connected terminals at `64`, cap `PUSH_ORDER` line items at `200`, cap offline outbox buffers at `500`, and whitelist `allowedOrderStatuses` / `allowedItemStatuses` while rejecting negative/non-finite totals.

3. **Financial, Backup, Path & Hardware Input Guards**:
   - **Deterministic Monetary Sanitization**: Both `CheckoutCalculator` and the Go backend must clamp/reject negative, `NaN`/`Infinity`, or > 100% discount/tax/fee/tip inputs and never allow discounts to exceed `subtotal`.
   - **Encrypted Backups, PII Redaction & Export Validation**: Binary `.enc` SQLite backups use authenticated **AES-256-GCM** supporting both device-bound **`CZBK2`** keys (`FlutterSecureStorage`, 96-bit IV, AAD `coozy_backup_v2`) and portable passphrase-protected **`CZBK3`** envelopes (16-byte random salt, RFC 2898 PBKDF2-HMAC-SHA256 `100,000` iterations, 96-bit IV, AAD `coozy_backup_v3_pbkdf2`) with SQLite 3 magic-header verification (`DatabaseBackupCrypto`). JSON exports validate finite non-negative amounts, positive IDs, and bounded tax rates on import, and redact sensitive employee PII (`idProof`, `idProofNumber`, `salary`, `addressLine1`, `addressLine2`) by default on native builds while retaining full employee records on Web (`DatabaseJsonExportService`). CSV exports neutralize formula-injection prefixes (`=`, `+`, `-`, `@`, `\t`, `\r`) on non-numeric cells (`ReportExportService.sanitizeCsvValue`).
   - **Sync Transport & Conflict Protection**: `SyncRemoteDataSourceImpl` enforces HTTPS (except loopback `localhost`/`127.0.0.1`/`::1`), applies a `20s` request timeout, attaches `X-Transaction-ID` UUIDv4 headers, and sanitizes HTTP error messages. `SyncQueueDao.resetPendingMutations()` only resets stale `PROCESSING` rows (preserving `FAILED` conflicts for operator triage) and `discardMutation()` blocks deletion of financial `invoices` mutations. Offline `InvoicesDao.createInvoice()` atomically enqueues `invoices` `CREATE` mutations with `idempotencyKey`, `orderHashId`, decimal-string totals, and `tenders`, while `VoidRefundLogLocalDataSourceImpl` dispatches `VOID` / `REFUND` mutations for voided or refunded invoices.
   - **Path, URI & Printer Sanitization**: File operations enforce directory containment (`PathSecurityHelper`, including `InvoicePdfPreviewScreen`), external links allow only `http`/`https` (without embedded `userInfo`) and `tel:` URIs (`UrlLaunchValidator`), and thermal printing strips C0/C1/ESC/GS/DLE control bytes (`EscPosTicketBuilder.sanitizeEscPosText`) while restricting printer hostnames to private/local/loopback IPv4, single-label, or `.local` mDNS targets plus valid Bluetooth MAC addresses (`ThermalPrinterService.isValidPrinterTarget`).
   - **Web CSP & Route Auth Guards**: Flutter Web (`web/index.html`) enforces `Content-Security-Policy` (`wasm-unsafe-eval`, `form-action 'self'`, `object-src 'none'`, `base-uri 'self'`) and `strict-origin-when-cross-origin`, and deep-linked routes require authenticated sessions via `AppRouter.evaluateRedirect`.

4. **On-Device Local AI Assistant Security & Privacy Boundary (`ai_assistant`)**:
   - **Role & Platform Gating**: Available across active native platforms (Android, iOS, Linux — disabled exclusively on Web via `kIsWeb` in `_IoDeviceCapabilityDataSource`, with unused `macos`/`windows` shells removed) powered by `flutter_edge_ai` (`^2.9.6`), `flutter_edge_ai_litertlm` (`^1.25.2`), and `memory_info` (`^0.1.0`), and restricted to privileged roles (`Owner`, `Manager`, `Admin`, `SuperUser` plus optional `ai:use` scope) via `AiAccessPolicy` and `AppRouter.evaluateRedirect` (including `initialPrompt` / `?prompt=` deep-linked routes).
   - **Policy Consent, Background Downloads & Logout Hygiene**: Model downloads, `.litertlm` imports, and chat turns require accepting versioned Terms & Accuracy Consent (`AiPolicyConstants.currentPolicyVersion = '1.0'`), which surfaces third-party model license notices and resets on logout in `AuthLocalDataSourceImpl`. Background model downloads (`AiAssistantRepositoryImpl` + `LocalAiModelDownloadNotifier` + `NotificationApi`) use Android `dataSync` foreground progress notifications (`ActionBroadcastReceiver` / `IsolateNameServer` port cancellation) and display only model name/size/percentage with zero store/customer PII.
   - **Prompt, Tool & PII Guardrails**: Prompts are capped at `1,000` characters, tools are strictly read-only (`8` scoped Drift/report executors), system instructions treat database strings strictly as untrusted data and refuse legal/tax/medical/HR-disciplinary decisions, free-text fields strip control characters with length caps, and walk-in waitlist guest names are masked (`_maskGuestName`) before entering model context. Mobile builds listen to `MemoryInfoPlugin().onMemoryPressure` to unload models under memory pressure alongside the `512 MB` free-RAM headroom check.



