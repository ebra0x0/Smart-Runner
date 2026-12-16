# AGENT_CONTEXT.md

> Project handoff brief for the next coding agent.
> Last updated: 2026-12-16

## 1. Project Idea — Smart Runner

Smart Runner is a **personal, offline-first Flutter assistant** for a credit-card distributor (runner) working with a bank in Egypt.

Its purpose is to help the runner answer: **“What should I do right now?”** It organizes card custody, delivery/return deadlines, customer follow-ups, addresses, and daily work.

### Critical business boundary

- The bank/company application remains the official system for transfers, delivery, returns, and final closure.
- Smart Runner is only a helper/personal tracking tool.
- **Never mark an operation as officially completed** unless the distributor explicitly confirms that it was completed in the official company system.
- Excel files are snapshots and may be outdated: cards can be transferred to the runner after the snapshot was generated.
- Some urgent/deadline cards may not appear in the Excel snapshot.
- Transfer-in cards may already have spent time with another runner; their effective deadline may differ.
- Do not invent business rules when the documentation does not define them. Identify the ambiguity and ask the project owner.

### Main workflow and data

The runner receives cards at the company branch, including cards transferred from another runner, then transfers them onto their own custody in the official system. A supervisor may provide an Excel snapshot of cards currently assigned to the runner.

Important Excel columns include:

`ZIP5`, `ISSUE`, `ISSUETXT`, `RUNNER`, `NAME`, `ADDRESS`, `SorResult`, `SorDate`, `CcResult`, `CcApp`, `IssueType`, `Receiving`, `FirstDay`, `Final`, `FinalGov`.

The file schema can vary, so import must support flexible header detection/mapping rather than relying on fixed column positions.

## 2. Architecture and Technical Direction

The agreed direction is:

- Flutter / Dart
- Feature-first Clean Architecture
- `flutter_bloc` / Cubit
- GetIt for dependency injection
- GoRouter for navigation
- Drift + SQLite for local persistence
- Arabic RTL and English localization
- Offline-first behavior

Continue the existing architecture and conventions. Do not rebuild the project or introduce a competing architecture without a clear, justified need.

Prioritize performance, memory safety, maintainability, SOLID, testability, reliable error handling, and a compact app size.

## 3. What Has Been Implemented

Based on the project history and the latest repository activity reviewed on 2026-12-16:

### Foundation and core features

- Initial project discovery and business requirements documentation (Task 1).
- Basic Flutter project structure and architecture (Task 2).
- Cards/custody functionality, including card listing, summaries, filters, and related repository/domain/UI tests.
- Follow-up functionality and customer contact management, including follow-up summaries and filters.
- Local database evolution for follow-up/appointment/contact-attempt requirements.
- Excel import and synchronization functionality.

### Excel import capabilities

The import work includes:

- Workbook decoding and support for flexible sheet/header parsing.
- Sheet selection and column mapping.
- Distributor-code scoping using the configured runner code.
- ZIP5 normalization/matching and duplicate detection.
- Preview and validation before committing an import.
- Import summaries and protection of existing local data.
- Reconciliation support for cards missing from a later Excel snapshot.
- Manual header-row selection and improved header-detection feedback.
- More detailed validation summaries/messages.
- Tests covering parser, import scope, repository/service behavior, and UI-related behavior.

### Recent commits reviewed

- `1bd1a49` — `feat: enhance Excel import validation with detailed error messages and summaries`
- `e056763` — `feat: enhance Excel import functionality with manual header row selection and improved UI interactions`

These commits add/improve header-row detection and manual selection, validation summaries, distributor-code handling, and import-preview interactions. Treat the actual repository code and tests as the source of truth; inspect the complete commits/diff before making further changes.

## 4. Active Git Branch

**The active local branch cannot be verified from the available GitHub information. Do not assume that a remote branch is the user's currently checked-out local branch.**

The remote repository currently exposes these branches:

- `main`
- `Import_Excel`
- `Follow_Ups`

The last previously confirmed working branch in the conversation history was `main`, but the recent Excel-import commits were reviewed afterward. Before editing, ask the user/inspect their local checkout for the actual current branch (`git branch --show-current`) and preserve any uncommitted work.

Repository: https://github.com/ebra0x0/Smart-Runner

## 5. Next Required Step

### Task 5.1 — Excel Import Safety Fixes & Verification

The next explicit step in the recent project handoff history is to finish hardening and verifying Excel import before moving on.

Start by:

1. Inspect the current repository state, branch, working tree, and recent commits. Do not overwrite or discard user changes.
2. Read the project `docs/` thoroughly. These documents contain agreed business rules and must take precedence over assumptions.
3. Review the full diffs for `1bd1a49` and `e056763`, then inspect the related parser, import service, preview UI, models, and tests.
4. Verify the known safety points:
   - Rows with a blank `RUNNER` must not be treated as cards belonging to the configured runner or as evidence that the runner has cards in the snapshot.
   - Manual column mappings must use the actual `columnIndex`, so duplicate header names do not map to the wrong column.
   - Conflicting/ambiguous mappings must block committing the import.
   - Manual header-row selection must validate the row number, invalidate stale parse/preview state, and re-parse consistently.
   - Validation feedback for large workbooks must be summarized; do not render thousands of individual warnings in the UI.
   - Invalid rows must not silently become valid imported cards, and import must remain transactional/safe.
5. Add or adjust regression tests for every confirmed issue.
6. Run formatting, static analysis, and the relevant/full test suite. Fix regressions introduced by the task.
7. If a representative real Excel file is available, verify the full flow: load → detect/select sheet and header row → map columns → preview → validate → commit → inspect resulting database state.
8. Report exactly what was verified, commands/tests and results, remaining risks, and the commit hash. Do not claim real-file verification if no real file was tested.

**Do not start a new feature until this safety/verification pass is complete.** Afterward, proceed according to the project's documented roadmap and confirm the next task with the owner.

## 6. Working Rules for the Next Agent

- Read `docs/` before changing business logic.
- Treat documented requirements and explicit owner decisions as authoritative.
- Do not invent missing business rules; ask concise questions when a decision is required.
- Extend existing layers and abstractions instead of duplicating them.
- Keep business logic out of widgets; use the established Cubit/use-case/repository boundaries.
- Preserve local data during imports and reconciliation.
- Never equate “present in Excel”, “in custody”, “delivered”, or “closed” unless the documented business rules explicitly define that transition.
- Include tests for business rules, edge cases, migrations, and import safety.
- Do not report a task as complete until code, tests, and verification results support that claim.
