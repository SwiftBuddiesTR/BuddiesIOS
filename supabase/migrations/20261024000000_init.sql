-- Buddies: profiles, events (with reporting/blocking), and learning content synced from GitHub.
--
-- Everything Buddies owns lives in the `buddies` schema so it can share a Supabase project
-- with other apps: no tables, functions or triggers in `public`, and no hooks on auth.users.
-- Moving to a dedicated project later is a dump of this schema. Apply with
-- supabase/apply-migrations.sh, never `supabase db push` (see supabase/README.md).

create schema if not exists buddies;

grant usage on schema buddies to anon, authenticated, service_role;

-- Same defaults Supabase gives `public`; row-level security below decides what each role sees.
alter default privileges in schema buddies grant select, insert, update, delete on tables to anon, authenticated, service_role;
alter default privileges in schema buddies grant usage, select on sequences to anon, authenticated, service_role;
alter default privileges in schema buddies grant execute on functions to anon, authenticated, service_role;


-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

create or replace function buddies.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Profiles
-- ---------------------------------------------------------------------------

create table buddies.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text unique check (username ~ '^[A-Za-z0-9_.-]{3,30}$'),
  full_name text check (char_length(full_name) <= 100),
  avatar_url text check (char_length(avatar_url) <= 500),
  github_url text check (github_url ~* '^https?://' and char_length(github_url) <= 200),
  linkedin_url text check (linkedin_url ~* '^https?://' and char_length(linkedin_url) <= 200),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger profiles_set_updated_at
  before update on buddies.profiles
  for each row execute function buddies.set_updated_at();

alter table buddies.profiles enable row level security;

-- Public profiles: no email or other private data lives in this table.
create policy "Profiles are public"
  on buddies.profiles for select
  to anon, authenticated
  using (true);

create policy "Users update their own profile"
  on buddies.profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Buddies shares auth.users with its host project, so it doesn't hook into sign-ups:
-- every host sign-up would otherwise get a Buddies profile. The app calls this right
-- after signing in instead; it creates the caller's profile on first use.
create or replace function buddies.ensure_profile(p_full_name text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  meta jsonb;
begin
  if uid is null then
    raise exception 'ensure_profile: not signed in';
  end if;

  select raw_user_meta_data into meta from auth.users where id = uid;

  insert into buddies.profiles as p (id, full_name, avatar_url)
  values (
    uid,
    left(coalesce(p_full_name, meta ->> 'full_name', meta ->> 'name'), 100),
    left(coalesce(meta ->> 'avatar_url', meta ->> 'picture'), 500)
  )
  on conflict (id) do update
    set full_name = coalesce(p.full_name, excluded.full_name);
end;
$$;

-- Deletes everything Buddies stores about the caller: their profile, and through it their
-- events, reports and blocks. The login itself lives in the shared auth.users and stays.
create or replace function buddies.delete_account()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from buddies.profiles where id = auth.uid();
$$;

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

create table buddies.event_categories (
  id text primary key,
  name text not null,
  color text not null check (color ~ '^#[0-9A-Fa-f]{6}$'),
  position int not null default 0
);

alter table buddies.event_categories enable row level security;

create policy "Event categories are public"
  on buddies.event_categories for select
  to anon, authenticated
  using (true);

insert into buddies.event_categories (id, name, color, position) values
  ('meeting', 'Meeting', '#FF0000', 1),
  ('study-buddy', 'Study Buddy', '#FF8C00', 2),
  ('places-to-work', 'Places to Work', '#006400', 3),
  ('swiftbuddies-event', 'SwiftBuddies Event', '#0000FF', 4);

create table buddies.events (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references buddies.profiles (id) on delete cascade,
  category_id text not null references buddies.event_categories (id),
  name text not null check (char_length(name) between 1 and 120),
  description text not null default '' check (char_length(description) <= 2000),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  -- Set automatically once an event collects enough reports.
  hidden boolean not null default false,
  created_at timestamptz not null default now(),
  check (ends_at >= starts_at)
);

create index events_ends_at_idx on buddies.events (ends_at);
create index events_owner_id_idx on buddies.events (owner_id);
create index events_category_id_idx on buddies.events (category_id);

create table buddies.blocked_users (
  blocker_id uuid not null default auth.uid() references buddies.profiles (id) on delete cascade,
  blocked_id uuid not null references buddies.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create index blocked_users_blocked_id_idx on buddies.blocked_users (blocked_id);

alter table buddies.blocked_users enable row level security;

create policy "Users see their own blocks"
  on buddies.blocked_users for select
  to authenticated
  using (blocker_id = (select auth.uid()));

create policy "Users block others"
  on buddies.blocked_users for insert
  to authenticated
  with check (blocker_id = (select auth.uid()));

create policy "Users unblock others"
  on buddies.blocked_users for delete
  to authenticated
  using (blocker_id = (select auth.uid()));

alter table buddies.events enable row level security;

create policy "Visible events are public"
  on buddies.events for select
  to anon, authenticated
  using (
    (not hidden or owner_id = (select auth.uid()))
    and not exists (
      select 1 from buddies.blocked_users b
      where b.blocker_id = (select auth.uid()) and b.blocked_id = events.owner_id
    )
  );

create policy "Users create their own events"
  on buddies.events for insert
  to authenticated
  with check (owner_id = (select auth.uid()) and not hidden);

create policy "Users update their own events"
  on buddies.events for update
  to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()) and not hidden);

create policy "Users delete their own events"
  on buddies.events for delete
  to authenticated
  using (owner_id = (select auth.uid()));

create table buddies.reports (
  id bigint generated always as identity primary key,
  reporter_id uuid not null default auth.uid() references buddies.profiles (id) on delete cascade,
  event_id uuid not null references buddies.events (id) on delete cascade,
  reason text not null check (char_length(reason) between 1 and 500),
  created_at timestamptz not null default now(),
  unique (reporter_id, event_id)
);

create index reports_event_id_idx on buddies.reports (event_id);

alter table buddies.reports enable row level security;

create policy "Users file reports"
  on buddies.reports for insert
  to authenticated
  with check (reporter_id = (select auth.uid()));

-- Hide an event after 3 distinct reports until someone reviews it in the dashboard.
create or replace function buddies.hide_reported_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select count(*) from buddies.reports where event_id = new.event_id) >= 3 then
    update buddies.events set hidden = true where id = new.event_id;
  end if;
  return new;
end;
$$;

create trigger reports_hide_event
  after insert on buddies.reports
  for each row execute function buddies.hide_reported_event();

-- ---------------------------------------------------------------------------
-- Learning content (written only by the content-sync Edge Function)
-- ---------------------------------------------------------------------------

create table buddies.modules (
  slug text primary key check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  title text not null,
  summary text not null default '',
  level text not null default 'beginner' check (level in ('beginner', 'intermediate', 'advanced')),
  tags text[] not null default '{}',
  authors jsonb not null default '[]',
  cover_url text,
  position int not null default 0,
  lesson_count int not null default 0,
  estimated_minutes int not null default 0,
  source_url text,
  updated_at timestamptz not null default now()
);

create table buddies.lessons (
  module_slug text not null references buddies.modules (slug) on delete cascade,
  slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  position int not null,
  title text not null,
  body_md text not null,
  estimated_minutes int not null default 1,
  source_url text,
  updated_at timestamptz not null default now(),
  primary key (module_slug, slug)
);

alter table buddies.modules enable row level security;
alter table buddies.lessons enable row level security;

create policy "Modules are public"
  on buddies.modules for select
  to anon, authenticated
  using (true);

create policy "Lessons are public"
  on buddies.lessons for select
  to anon, authenticated
  using (true);

-- Replaces all content with the payload in one transaction. Rows only get a new
-- updated_at when their content actually changed.
create or replace function buddies.sync_content(payload jsonb)
returns jsonb
language plpgsql
set search_path = ''
as $$
declare
  m jsonb;
  l jsonb;
  module_slugs text[];
  lesson_slugs text[];
  lesson_total int := 0;
begin
  if jsonb_typeof(payload -> 'modules') <> 'array' or jsonb_array_length(payload -> 'modules') = 0 then
    raise exception 'sync_content: payload has no modules; refusing to wipe content';
  end if;

  select array_agg(x ->> 'slug') into module_slugs
  from jsonb_array_elements(payload -> 'modules') x;

  delete from buddies.modules where slug <> all (module_slugs);

  for m in select * from jsonb_array_elements(payload -> 'modules') loop
    insert into buddies.modules as t (
      slug, title, summary, level, tags, authors, cover_url, position,
      lesson_count, estimated_minutes, source_url
    ) values (
      m ->> 'slug',
      m ->> 'title',
      coalesce(m ->> 'summary', ''),
      coalesce(m ->> 'level', 'beginner'),
      coalesce(array(select jsonb_array_elements_text(m -> 'tags')), '{}'),
      coalesce(m -> 'authors', '[]'),
      m ->> 'cover_url',
      coalesce((m ->> 'position')::int, 0),
      coalesce((m ->> 'lesson_count')::int, 0),
      coalesce((m ->> 'estimated_minutes')::int, 0),
      m ->> 'source_url'
    )
    on conflict (slug) do update set
      title = excluded.title,
      summary = excluded.summary,
      level = excluded.level,
      tags = excluded.tags,
      authors = excluded.authors,
      cover_url = excluded.cover_url,
      position = excluded.position,
      lesson_count = excluded.lesson_count,
      estimated_minutes = excluded.estimated_minutes,
      source_url = excluded.source_url,
      updated_at = now()
    where (t.title, t.summary, t.level, t.tags, t.authors, t.cover_url, t.position,
           t.lesson_count, t.estimated_minutes, t.source_url)
      is distinct from
          (excluded.title, excluded.summary, excluded.level, excluded.tags, excluded.authors,
           excluded.cover_url, excluded.position, excluded.lesson_count,
           excluded.estimated_minutes, excluded.source_url);

    select coalesce(array_agg(x ->> 'slug'), '{}') into lesson_slugs
    from jsonb_array_elements(m -> 'lessons') x;

    delete from buddies.lessons
    where module_slug = m ->> 'slug' and slug <> all (lesson_slugs);

    for l in select * from jsonb_array_elements(m -> 'lessons') loop
      insert into buddies.lessons as t (
        module_slug, slug, position, title, body_md, estimated_minutes, source_url
      ) values (
        m ->> 'slug',
        l ->> 'slug',
        (l ->> 'position')::int,
        l ->> 'title',
        l ->> 'body_md',
        coalesce((l ->> 'estimated_minutes')::int, 1),
        l ->> 'source_url'
      )
      on conflict (module_slug, slug) do update set
        position = excluded.position,
        title = excluded.title,
        body_md = excluded.body_md,
        estimated_minutes = excluded.estimated_minutes,
        source_url = excluded.source_url,
        updated_at = now()
      where (t.position, t.title, t.body_md, t.estimated_minutes, t.source_url)
        is distinct from
            (excluded.position, excluded.title, excluded.body_md,
             excluded.estimated_minutes, excluded.source_url);
      lesson_total := lesson_total + 1;
    end loop;
  end loop;

  return jsonb_build_object('modules', array_length(module_slugs, 1), 'lessons', lesson_total);
end;
$$;

-- ---------------------------------------------------------------------------
-- Function access
-- ---------------------------------------------------------------------------

-- The default privileges above grant EXECUTE to everyone; narrow it per function.
revoke execute on function buddies.sync_content(jsonb) from public, anon, authenticated;
grant execute on function buddies.sync_content(jsonb) to service_role;

revoke execute on function buddies.ensure_profile(text) from public, anon;
revoke execute on function buddies.delete_account() from public, anon;
grant execute on function buddies.ensure_profile(text), buddies.delete_account() to authenticated;

-- Trigger functions are only called by their triggers.
revoke execute on function buddies.set_updated_at() from public, anon, authenticated;
revoke execute on function buddies.hide_reported_event() from public, anon, authenticated;
