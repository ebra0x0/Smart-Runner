#!/usr/bin/env bash
# Regenerates Drift code and the migration artefacts. Run from the project root
# after every change to a table, converter or DAO.
set -euo pipefail

flutter pub get
dart run build_runner build --delete-conflicting-outputs
# Dumps the current schema into drift_schemas/ and generates the test helpers
# used by test/core/database/migration_test.dart. Re-run after bumping
# schemaVersion (see docs/DATABASE_ARCHITECTURE.md, "Changing the schema").
dart run drift_dev make-migrations
