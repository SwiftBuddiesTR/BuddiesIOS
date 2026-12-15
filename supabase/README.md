# Buddies backend (Supabase)

Buddies has no server of its own. It shares a Supabase project with another app and keeps
everything it owns in the **`buddies` schema**: tables, functions, triggers, policies and its own
migration ledger. Nothing lives in `public`, and nothing hooks into `auth.users`. Moving to a
dedicated project later means dumping that one schema and its edge function.

| Piece | What it does |
| --- | --- |
| `migrations/` | The `buddies` schema: `profiles`, `events`, `event_categories`, `reports`, `blocked_users`, `modules`, `lessons`, plus `sync_content`, `ensure_profile` and `delete_account` |
| `apply-migrations.sh` | Applies new migrations, tracked in `buddies.schema_migrations` |
| `functions/buddies-content-sync` | Reads `content/` from GitHub, validates it, and replaces `modules`/`lessons` in one transaction |
| `../.github/workflows/content-sync.yml` | Calls `buddies-content-sync` on pushes to `content/**` on `dev`, and daily |

The host project's URL and keys are kept out of this repository.

## Access rules (RLS)

- Anyone, signed in or not, can read profiles, visible events, categories, modules and lessons.
- Signed-in users can create events and edit or delete only their own events and profile.
- Signed-in users can report an event or block its organizer. An event with 3 reports is hidden until someone reviews it in the dashboard (`events.hidden`). Blocked organizers' events are filtered out for the blocker.
- Only the service role (the `buddies-content-sync` function) can write learning content.

## Sign-in

Sign-in is **off** for now (`SUPABASE_APPLE_ENABLED` and `SUPABASE_GOOGLE_ENABLED` in `Project.swift`).
Logins live in the host project's `auth.users`, and Sign in with Apple gives the same user ID to
every app on one Apple team, so turning it on means people who use both apps share one login.
Browsing works without an account.

When it's on:
- The app calls `buddies.ensure_profile()` after each sign-in to create the profile, instead of a
  trigger on `auth.users` that would also fire for the other app's sign-ups.
- "Delete account" calls `buddies.delete_account()`, which removes the profile and, through it,
  the person's events, reports and blocks. The shared login stays.
- Apple sign-in also needs `com.dogukaank.SwiftBuddiesIOS` added to the host project's
  Apple provider client IDs (Authentication → Sign In / Providers → Apple).

## Building the app

The app reads the host project's URL and publishable key at `tuist generate` time:

```sh
export TUIST_SUPABASE_URL="https://<project-ref>.supabase.co"
export TUIST_SUPABASE_PUBLISHABLE_KEY="sb_publishable_…"
tuist generate
```

Without them the app still builds and runs; Learn, Map and Profile show their error states.

## Deploying changes

Never run `supabase db push`, `supabase config push` or `supabase link` + push from this folder:
they act on the whole host project, including the other app's migrations and auth settings.

```sh
# Database: applies files in migrations/ that haven't run yet. Needs psql (brew install libpq).
BUDDIES_DB_URL='postgresql://…' supabase/apply-migrations.sh

# Edge function
supabase functions deploy buddies-content-sync --project-ref <project-ref> --use-api
```

The `buddies` schema must be listed under **Project Settings → Data API → Exposed schemas**, next
to the host app's schemas. Add it to the host app's `supabase/config.toml` `[api] schemas` too, or
its next `config push` will remove it.

## Secrets

| Where | Name | Value |
| --- | --- | --- |
| Supabase function secrets | `BUDDIES_SYNC_SECRET` | Shared secret for `buddies-content-sync` |
| Supabase function secrets | `BUDDIES_CONTENT_REF` | Branch to read content from (`dev`) |
| GitHub Actions secret | `BUDDIES_SUPABASE_URL` | The host project's URL |
| GitHub Actions secret | `CONTENT_SYNC_SECRET` | Same value as `BUDDIES_SYNC_SECRET` |

Function secrets are shared by every function in the project, hence the `BUDDIES_` prefix.

Run the sync by hand from the Actions tab (**Content sync → Run workflow**).

## Local development

`supabase start` runs a local stack with only Buddies in it (`config.toml` is for local use only).
The local CLI applies `migrations/` itself.
