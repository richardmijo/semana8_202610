# Reporta Loja — Local Persistence & Preferences Reference App

Reference implementation for **Week 8 · Local Databases and Preferences in Flutter** (`LTI_05U_PRM` Mobile Programming, UIDE Loja).

This application demonstrates production-grade local storage patterns in Flutter across three complementary mechanisms:

- **Structured relational storage (`sqflite`)**: Complete CRUD lifecycle, parameterized queries (`whereArgs`), schema migrations (`v1 → v2`), indexes, pagination, atomic transactions (`txn`), and batch writes (`Batch`).
- **Lightweight key-value preferences (`shared_preferences`)**: Modern `SharedPreferencesWithCache` API with an explicit `allowList`, synchronous startup hydration before `runApp()` (zero theme/locale flicker), and device- vs. user-scoped keys.
- **Secure storage & data governance (`flutter_secure_storage`)**: Encrypted session token persistence, complete sign-out erasure (LOPDP data minimization & suppression principles), and explicit Android Auto Backup exclusion rules.

> **Language convention:** All source code (directories, files, classes, methods, variables, SQL schema, and Android XML resources) is written in English following industry standards. Inline comments are written in Spanish to support classroom instruction.

---

## Architecture

The codebase enforces a strict separation between presentation and persistence: **no file under `lib/screens/` imports `sqflite`, `shared_preferences`, or `flutter_secure_storage`**.

```text
lib/
├── main.dart                       # Startup hydration before runApp() and ValueNotifier wiring
├── state/
│   └── preferences_state.dart      # Reactive ValueNotifiers for ThemeMode and Locale
├── models/
│   ├── neighborhood.dart           # Read-only in-memory catalog of Loja neighborhoods
│   ├── note.dart                   # NotesTable constants + immutable Note model (toMap/fromMap/copyWith)
│   └── note_sort_order.dart        # Enum-backed safe ORDER BY clauses (no raw user strings)
├── data/
│   ├── local_database.dart         # Singleton Future<Database>, PRAGMA foreign_keys, v1→v2 migrations, deleteDatabase
│   ├── notes_repository.dart       # Parameterized CRUD, pagination, counts, transactions, and batch inserts
│   ├── app_preferences.dart        # Typed wrapper over SharedPreferencesWithCache with allowList
│   └── session_manager.dart        # Encrypted token storage and full local data wipe on sign-out
├── l10n/
│   └── app_strings.dart            # Bilingual UI strings (EN / ES) for live locale-persistence demos
└── screens/
    ├── welcome_screen.dart         # First-launch onboarding gated by a boolean preference
    ├── notes_screen.dart           # Notes list (loading/error/empty/data), search, sort, pagination, swipe-to-delete + Undo
    ├── note_editor_screen.dart     # Shared create/edit form with validation, v2 neighborhood selector, double-tap guard
    └── settings_screen.dart        # Theme & language controls, batch sample loader, and secure sign-out flow
```

---

## Local Database Schema (`reporta_loja.db`)

### Table: `notes`

Naming convention: plural lowercase table names, `snake_case` SQL columns, and `camelCase` Dart fields. All type conversions live exclusively in `Note.toMap()` and `Note.fromMap()`.

| Column | SQLite Type | Dart Type | Serialization | Introduced |
| :--- | :--- | :--- | :--- | :---: |
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | `int?` | Omitted on insert when `null` so SQLite generates it | v1 |
| `title` | `TEXT NOT NULL` | `String` | Direct | v1 |
| `content` | `TEXT NOT NULL DEFAULT ''` | `String` | Direct | v1 |
| `created_at` | `INTEGER NOT NULL` | `DateTime` | `millisecondsSinceEpoch` ↔ `DateTime.fromMillisecondsSinceEpoch` | v1 |
| `updated_at` | `INTEGER` | `DateTime?` | `millisecondsSinceEpoch` or `null` | v1 |
| `is_synced` | `INTEGER NOT NULL DEFAULT 0` | `bool` | `1` / `0` ↔ `== 1` | v1 |
| `neighborhood_id` | `INTEGER` | `int?` | Direct reference to the neighborhood catalog | v2 |

### Schema Migration History (`LocalDatabase`)

| Version | Changes | Migration Strategy |
| :---: | :--- | :--- |
| **1** | Creates initial `notes` table with 6 columns | `LocalDatabase.createNotesV1(batch)` |
| **2** | Adds nullable `neighborhood_id` column and creates index `idx_notes_created_at` on `created_at` | `LocalDatabase.migrateV2(batch)` executed in `onUpgrade` (`if (oldVersion < 2)`) and replayed in `onCreate` for fresh installs |

Key invariants enforced in `LocalDatabase`:
- Holds a single `Future<Database>?` reference (preventing concurrent open races).
- Enables `PRAGMA foreign_keys = ON` in `onConfigure` on every connection.
- Uses independent `if` blocks in `onUpgrade` (never `else if`) so multi-version jumps execute sequentially.
- Deletes the database via `deleteDatabase(path)` rather than `File.delete()` to avoid leaving orphaned `-journal` / `-wal` files.

---

## Preferences Inventory (`SharedPreferencesWithCache`)

All keys are declared centrally in `AppPreferences.allowedKeys`:

| Key | Storage Type | Default | Scope | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| `theme_mode` | `String` (`ThemeMode.name`) | `ThemeMode.system` | Device | Persists system, light, or dark theme without startup flicker |
| `locale` | `String` (ISO code) or absent | `null` (OS locale) | Device | Persists `es`, `en`, or removes the key to follow device language |
| `onboarding_seen` | `bool` | `false` | Device | Displays `WelcomeScreen` only on first launch |
| `note_sort_order` | `String` (`NoteSortOrder.name`) | `NoteSortOrder.recent` | User | Persists active list sorting; cleared on sign-out |

---

## Local Data Governance & Security Matrix

Aligned with **OWASP MASVS-STORAGE** and Ecuador's **LOPDP** (data minimization, proportional security, and right to erasure):

| Data Element | Storage Location | Rationale | Personal Data | Cloud Backup | Retention / Erasure |
| :--- | :--- | :--- | :---: | :---: | :--- |
| Theme & language | `SharedPreferencesWithCache` | Small device-level UI settings read synchronously at startup | No | Included | App uninstall / clear data |
| List sort order | `SharedPreferencesWithCache` | Lightweight user convenience setting | No | Included | Cleared on sign-out |
| Field notes | SQLite (`reporta_loja.db`) | Structured, searchable, paginated offline-first collection | Potentially | **Excluded** (`backup_rules.xml`) | Note deletion or sign-out (`deleteDatabase`) |
| Loja neighborhoods | In-memory constant (`neighborhood.dart`) | Small static read-only catalog | No | N/A | Static |
| Session token | `FlutterSecureStorage` | Authentication secret encrypted via Keychain / Keystore | Yes (credential) | **Excluded** (`backup_rules.xml`) | Deleted on sign-out |
| Passwords & roles | **Never stored locally** | Passwords are never persisted on-device; authorization is enforced server-side | Yes | N/A | Never persisted |

### Android Auto Backup Configuration

Explicit backup rules are configured in `android/app/src/main/AndroidManifest.xml`:
- **Android 12+ (`API 31+`)**: `android/app/src/main/res/xml/backup_rules.xml` (`android:dataExtractionRules`)
- **Android < 12**: `android/app/src/main/res/xml/backup_rules_legacy.xml` (`android:fullBackupContent`)

Both files exclude `reporta_loja.db` and `FlutterSecureStorage.xml` from cloud backup while allowing non-sensitive appearance preferences to back up normally.

---

## Getting Started

### Prerequisites

- Flutter SDK (`>=3.47.0`) / Dart SDK (`>=3.14.2`)
- Android / iOS device or emulator (for running the app on-device)

### Install & Run

```bash
flutter pub get
flutter run
```

> **Note:** After adding native plugins (`sqflite`, `shared_preferences`, `flutter_secure_storage`), perform a full stop and cold restart rather than Hot Reload to register native platform channels properly.

### Static Analysis & Automated Tests

The test suite runs entirely on the host machine using `sqflite_common_ffi` (in-memory and temporary SQLite files) and in-memory fakes for preferences and secure storage:

```bash
flutter analyze
flutter test
```

What is covered:
- `test/notes_repository_test.dart`: Full CRUD, `DateTime`/`bool` serialization, apostrophe handling (`Reunión con D'Angelo`), SQL injection resistance (`x' OR '1'='1`), batch inserts, pending counts, atomic sync transactions, pagination, and a real **v1 → v2 on-disk schema migration test**.
- `test/preferences_and_session_test.dart`: Default system fallbacks, resilience against legacy/corrupted values, `null` locale removal, encrypted token lifecycle, and full sign-out cleanup (verifying device preferences survive while user data and DB are wiped).
- `test/widget_test.dart`: End-to-end UI flow from first-launch onboarding through note creation and list verification.

---

## Manual Persistence Verification Checklist (On-Device)

1. **First launch**: Verify `WelcomeScreen` appears once, tap **Get started**, close and reopen → lands directly on `NotesScreen`.
2. **SQLite survival**: Load sample notes via **Settings → Load sample Loja notes (Batch)** or create 3 notes → swipe the app away from Recents and reopen → all notes remain intact.
3. **Force stop**: Edit an existing note → Force Stop the app from OS Settings and reopen → edits persist.
4. **Zero-flicker preferences**: Switch theme to Dark, language to English/Spanish, and sort order to Title → reboot the device and reopen → preferences apply immediately on the first frame.
5. **Parameterized search (`whereArgs`)**: Search `D'Angelo` (returns matching note with zero syntax errors) and `x' OR '1'='1` (returns zero results).
6. **Undo deletion**: Swipe a note to delete it and tap **Undo** → the note is restored with its metadata intact.
7. **Secure sign-out**: Simulate sign-in in **Settings**, then tap **Sign out** → verifies token, local SQLite database, and user sort preference are wiped while device theme and language remain.
