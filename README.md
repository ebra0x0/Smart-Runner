<<<<<<< HEAD
# Runner Assistant

Personal, offline-first Flutter assistant for a bank credit-card distributor in
Egypt. This repository currently contains the **Task 2 foundation only**:
structure, DI, routing, localization (Arabic RTL / English LTR), theme, error
handling, logging, a placeholder shell and foundation tests. No business
features exist yet. Business requirements: `docs/business/` (Task 1).
Architecture: `docs/ARCHITECTURE.md`.

## First-time setup

The platform folders (`android/`, `ios/`, ...) are not included. From this
folder run:

```bash
flutter create . --project-name smart_runner --platforms=android,ios
rm -f test/widget_test.dart   # the template test references a MyApp that does not exist
flutter pub get
flutter gen-l10n              # regenerates lib/core/localization/generated/
dart format .
flutter analyze
flutter test
```

`flutter create .` must not replace `lib/`, `pubspec.yaml` or `analysis_options.yaml`;
check `git diff` afterwards. If `flutter gen-l10n` changes the generated files, keep the
regenerated ones (the committed copy was written by hand to mirror the generator).
=======
# Smart-Runner
>>>>>>> 4c722d934f9a7827ac1b0f34fd2e65030c1043bb
