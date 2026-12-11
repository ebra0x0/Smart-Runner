# Smart Runner

Personal, offline-first Flutter assistant for bank credit-card distributors ("runners") in Egypt.

Smart Runner answers one question: **"What should I do right now?"** It imports the daily Excel snapshot the supervisor exports, keeps every card in custody organised, tracks appointments, contact attempts, delivery attempts, vouchers and closings, and warns about deadlines before they are missed. Everything works without internet.

> **This app is not the company's official system.** The distributor keeps using the company system for transferring cards into custody, confirming delivery, returning cards, closing cards and updating official status. Smart Runner never presents an operation as officially completed unless the distributor explicitly confirms it was done in the company system.

---

## Status

| Task | Scope | State |
|---|---|---|
| Task 1 | Business discovery and requirements analysis (`docs/business/`) | Complete |
| Task 2 | Foundation: structure, DI, routing, localization, theme, errors, logging | Complete |
| Task 3 | Drift/SQLite database layer and `.xlsx` Excel import | Complete |
| Task 4 | First business feature (Cards / Custody screen) | Not started |
| Task 5 | Excel import hardening and smart synchronization | Implemented |

**Current HEAD:** `b59209f` — "Task 3: Drift database layer and xlsx-only Excel import" (7 Dec 2026).

What exists today: a working local database, a working Excel importer, and a navigable app shell whose feature screens are still placeholders. Today, Cards, Follow-ups, Route, Closing and Excel Import have **presentation placeholders only**; no business logic is wired to the UI yet.

---

## Table of contents

1. [Requirements](#requirements)
2. [First-time setup](#first-time-setup)
3. [Running the app](#running-the-app)
4. [Code generation](#code-generation)
5. [Tests and quality gates](#tests-and-quality-gates)
6. [Project structure](#project-structure)
7. [Architecture](#architecture)
8. [Database layer](#database-layer)
9. [Excel import](#excel-import)
10. [Localization](#localization)
11. [Privacy and logging rules](#privacy-and-logging-rules)
12. [Documentation map](#documentation-map)
13. [Contributing conventions](#contributing-conventions)
14. [Roadmap](#roadmap)

---

## Requirements

| Tool | Version |
|---|---|
| Dart SDK | `^3.8.1` |
| Flutter | Stable channel matching Dart 3.8+ |
| Target platforms | Android, iOS |

Main dependencies: `flutter_bloc ^8.1.6`, `get_it ^8.0.0`, `go_router ^14.0.0`, `drift ^2.26.0`, `drift_flutter ^0.2.4`, `excel ^4.0.6`, `intl`, `flutter_localizations`.
Dev dependencies: `build_runner ^2.4.15`, `drift_dev ^2.26.0`, `flutter_lints ^5.0.0`, `flutter_test`.

---

## First-time setup

The platform folders (`android/`, `ios/`, ...) are **not** committed. Generate them once after cloning:

```bash
git clone https://github.com/ebra0x0/Smart-Runner.git
cd Smart-Runner

flutter create . --project-name smart_runner --platforms=android,ios
rm -f test/widget_test.dart      # template test references a MyApp that does not exist

flutter pub get
flutter gen-l10n                 # regenerates lib/core/localization/generated/
dart run build_runner build --delete-conflicting-outputs

dart format .
flutter analyze
flutter test
```

`flutter create .` must not replace `lib/`, `pubspec.yaml` or `analysis_options.yaml`. Check `git diff` afterwards and revert anything it touched in those paths.

If `flutter gen-l10n` changes the generated localization files, keep the regenerated ones: the committed copy was written by hand to mirror the generator output.

---

## Running the app

```bash
flutter run                      # default device
flutter run -d <device-id>       # specific device
flutter run --release            # release build
```

Build artefacts:

```bash
flutter build apk --release
flutter build appbundle --release
flutter build ios --release
```

The app starts through `main.dart` → `bootstrap()`. If startup fails, `StartupFailureApp` is rendered instead; it works without dependency injection so a broken container still shows a readable screen rather than a grey error.

---

## Code generation

Drift tables and the localization files are generated. Never edit generated output by hand.

```bash
dart run build_runner build --delete-conflicting-outputs   # one-off
dart run build_runner watch  --delete-conflicting-outputs  # while developing
flutter gen-l10n                                           # after editing ARB files
```

Generated and excluded from manual edits:
