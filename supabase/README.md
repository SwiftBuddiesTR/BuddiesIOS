# Buddies backend (Supabase)

Everything server-side lives here: one Postgres schema with row-level security, plus two Edge Functions. There is no other backend.

| Piece | What it does |
| --- | --- |
| `migrations/` | `profiles`, `events`, `event_categories`, `reports`, `blocked_users`, `modules`, `lessons`, and the `sync_content` function |
| `functions/content-sync` | Reads `content/` from GitHub, validates it, and replaces `modules`/`lessons` in one transaction |
| `functions/delete-account` | Deletes the caller's account (App Store requirement); their data cascades |
| `../.github/workflows/content-sync.yml` | Calls `content-sync` on pushes to `content/**` on `dev`, and daily |

## Access rules (RLS)

- Anyone, signed in or not, can read profiles, visible events, categories, modules and lessons.
- Signed-in users can create events and edit or delete only their own events and profile.
- Signed-in users can report an event or block its organizer. An event with 3 reports is hidden until someone reviews it in the dashboard (`events.hidden`). Blocked organizers' events are filtered out for the blocker.
- Only the service role (the `content-sync` function) can write learning content.

## Deploying changes

```sh
supabase link --project-ref hhtqatpehtpqobjlrgst
supabase db push                     # new files in migrations/
supabase functions deploy content-sync --use-api
supabase functions deploy delete-account --use-api
supabase config push                 # auth settings in config.toml
```

## Secrets

| Where | Name | Value |
| --- | --- | --- |
| Supabase function secrets | `SYNC_SECRET` | Shared secret for `content-sync` |
| Supabase function secrets | `CONTENT_REF` | Branch to read content from (`dev`) |
| GitHub Actions secret | `CONTENT_SYNC_SECRET` | Same value as `SYNC_SECRET` |
| GitHub Actions variable | `SUPABASE_URL` | `https://hhtqatpehtpqobjlrgst.supabase.co` |

Run the sync by hand from the Actions tab (**Content sync → Run workflow**).

## Enabling Google sign-in

Apple sign-in works out of the box. Google needs a one-time setup:

1. In Google Cloud Console, create an OAuth client of type **Web application**.
2. Add `https://hhtqatpehtpqobjlrgst.supabase.co/auth/v1/callback` as an authorized redirect URI.
3. In `config.toml`, set `[auth.external.google] enabled = true`, then run
   `SUPABASE_AUTH_EXTERNAL_GOOGLE_CLIENT_ID=… SUPABASE_AUTH_EXTERNAL_GOOGLE_SECRET=… supabase config push`.
4. In `Project.swift`, set `SUPABASE_GOOGLE_ENABLED` to `true`.

## Free plan note

The project is on Supabase's Free plan, which pauses projects after a week of inactivity. The daily content-sync run keeps it active.
