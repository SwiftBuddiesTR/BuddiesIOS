#!/usr/bin/env bash
# Applies the supabase/migrations/*.sql files that haven't run yet to the host project's database.
#
# Buddies shares its Supabase project with another app, so it keeps its own ledger in
# buddies.schema_migrations instead of the host's supabase_migrations history. Never run
# `supabase db push` for Buddies: it would compare against the host app's migrations.
#
# Usage:
#   BUDDIES_DB_URL='postgresql://…' supabase/apply-migrations.sh [--dry-run]
#
# BUDDIES_DB_URL is the host project's Session pooler connection string
# (Dashboard → Connect). Needs psql: `brew install libpq`.
set -euo pipefail

: "${BUDDIES_DB_URL:?Set BUDDIES_DB_URL to the host project's Session pooler connection string.}"
dry_run=false
[[ "${1:-}" == "--dry-run" ]] && dry_run=true

PSQL=$(command -v psql || echo /opt/homebrew/opt/libpq/bin/psql)
[[ -x "$PSQL" ]] || { echo "psql not found. Install it with: brew install libpq" >&2; exit 1; }
run_psql() { "$PSQL" "$BUDDIES_DB_URL" -X -q -v ON_ERROR_STOP=1 "$@"; }

cd "$(dirname "$0")/migrations"

run_psql -c "
  create schema if not exists buddies;
  create table if not exists buddies.schema_migrations (
    version text primary key,
    applied_at timestamptz not null default now()
  );
  -- Not part of the API: no policies, so anon and authenticated can't read it.
  alter table buddies.schema_migrations enable row level security;
"

applied=$(run_psql -At -c "select version from buddies.schema_migrations")

for file in *.sql; do
  version="${file%%_*}"
  if grep -qx "$version" <<<"$applied"; then
    continue
  fi
  if $dry_run; then
    echo "would apply $file"
    continue
  fi
  echo "applying $file"
  # One transaction per file: the migration and its ledger row land together or not at all.
  run_psql --single-transaction \
    -f "$file" \
    -c "insert into buddies.schema_migrations (version) values ('$version')"
done

echo "buddies schema is up to date"
