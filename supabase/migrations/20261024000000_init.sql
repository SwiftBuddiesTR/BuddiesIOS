-- Buddies: profiles, events (with reporting/blocking), and learning content synced from GitHub.

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

create or replace function public.set_updated_at()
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

create table public.profiles (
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
  before update on public.profiles
  for each row execute function public.set_updated_at();

alter table public.profiles enable row level security;

-- Public profiles: no email or other private data lives in this table.
create policy "Profiles are public"
  on public.profiles for select
  to anon, authenticated
  using (true);

create policy "Users update their own profile"
  on public.profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Create a profile row for every new auth user.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, avatar_url)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'), 100),
    left(coalesce(new.raw_user_meta_data ->> 'avatar_url', new.raw_user_meta_data ->> 'picture'), 500)
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

create table public.event_categories (
  id text primary key,
  name text not null,
  color text not null check (color ~ '^#[0-9A-Fa-f]{6}$'),
  position int not null default 0
);

alter table public.event_categories enable row level security;

create policy "Event categories are public"
  on public.event_categories for select
  to anon, authenticated
  using (true);

insert into public.event_categories (id, name, color, position) values
  ('meeting', 'Meeting', '#FF0000', 1),
  ('study-buddy', 'Study Buddy', '#FF8C00', 2),
  ('places-to-work', 'Places to Work', '#006400', 3),
  ('swiftbuddies-event', 'SwiftBuddies Event', '#0000FF', 4);

create table public.events (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  category_id text not null references public.event_categories (id),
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

create index events_ends_at_idx on public.events (ends_at);
create index events_owner_id_idx on public.events (owner_id);
create index events_category_id_idx on public.events (category_id);

create table public.blocked_users (
  blocker_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create index blocked_users_blocked_id_idx on public.blocked_users (blocked_id);

alter table public.blocked_users enable row level security;

create policy "Users see their own blocks"
  on public.blocked_users for select
  to authenticated
  using (blocker_id = (select auth.uid()));

create policy "Users block others"
  on public.blocked_users for insert
  to authenticated
  with check (blocker_id = (select auth.uid()));

create policy "Users unblock others"
  on public.blocked_users for delete
  to authenticated
  using (blocker_id = (select auth.uid()));

alter table public.events enable row level security;

create policy "Visible events are public"
  on public.events for select
  to anon, authenticated
  using (
    (not hidden or owner_id = (select auth.uid()))
    and not exists (
      select 1 from public.blocked_users b
      where b.blocker_id = (select auth.uid()) and b.blocked_id = events.owner_id
    )
  );

create policy "Users create their own events"
  on public.events for insert
  to authenticated
  with check (owner_id = (select auth.uid()) and not hidden);

create policy "Users update their own events"
  on public.events for update
  to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()) and not hidden);

create policy "Users delete their own events"
  on public.events for delete
  to authenticated
  using (owner_id = (select auth.uid()));

create table public.reports (
  id bigint generated always as identity primary key,
  reporter_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  event_id uuid not null references public.events (id) on delete cascade,
  reason text not null check (char_length(reason) between 1 and 500),
  created_at timestamptz not null default now(),
  unique (reporter_id, event_id)
);

create index reports_event_id_idx on public.reports (event_id);

alter table public.reports enable row level security;

create policy "Users file reports"
  on public.reports for insert
  to authenticated
  with check (reporter_id = (select auth.uid()));

-- Hide an event after 3 distinct reports until someone reviews it in the dashboard.
create or replace function public.hide_reported_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select count(*) from public.reports where event_id = new.event_id) >= 3 then
    update public.events set hidden = true where id = new.event_id;
  end if;
  return new;
end;
$$;

create trigger reports_hide_event
  after insert on public.reports
  for each row execute function public.hide_reported_event();

-- ---------------------------------------------------------------------------
-- Learning content (written only by the content-sync Edge Function)
-- ---------------------------------------------------------------------------

create table public.modules (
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

create table public.lessons (
  module_slug text not null references public.modules (slug) on delete cascade,
  slug text not null check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  position int not null,
  title text not null,
  body_md text not null,
  estimated_minutes int not null default 1,
  source_url text,
  updated_at timestamptz not null default now(),
  primary key (module_slug, slug)
);

alter table public.modules enable row level security;
alter table public.lessons enable row level security;

create policy "Modules are public"
  on public.modules for select
  to anon, authenticated
  using (true);

create policy "Lessons are public"
  on public.lessons for select
  to anon, authenticated
  using (true);

-- Replaces all content with the payload in one transaction. Rows only get a new
-- updated_at when their content actually changed.
create or replace function public.sync_content(payload jsonb)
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

  delete from public.modules where slug <> all (module_slugs);

  for m in select * from jsonb_array_elements(payload -> 'modules') loop
    insert into public.modules as t (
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

    delete from public.lessons
    where module_slug = m ->> 'slug' and slug <> all (lesson_slugs);

    for l in select * from jsonb_array_elements(m -> 'lessons') loop
      insert into public.lessons as t (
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

-- Supabase grants EXECUTE on new functions to anon/authenticated by default.
revoke execute on function public.sync_content(jsonb) from public, anon, authenticated;
grant execute on function public.sync_content(jsonb) to service_role;
