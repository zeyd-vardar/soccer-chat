-- Canonical football catalog used by the MVP. Provider identifiers remain
-- text because Flutter domain models and chat routes use them as strings.

create table if not exists public.leagues (
  id text primary key,
  provider text not null default 'api_football',
  provider_id text not null,
  name text not null,
  country text not null,
  logo_url text not null default '',
  is_enabled boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint leagues_id_not_blank check (char_length(btrim(id)) > 0),
  constraint leagues_provider_not_blank check (char_length(btrim(provider)) > 0),
  constraint leagues_provider_id_not_blank check (char_length(btrim(provider_id)) > 0),
  constraint leagues_provider_identity_unique unique (provider, provider_id)
);

insert into public.leagues (
  id,
  provider,
  provider_id,
  name,
  country,
  logo_url,
  is_enabled
)
values (
  'super-lig',
  'api_football',
  '203',
  'Süper Lig',
  'Türkiye',
  '',
  true
)
on conflict (id) do update
set provider = excluded.provider,
    provider_id = excluded.provider_id,
    name = excluded.name,
    country = excluded.country,
    is_enabled = excluded.is_enabled;

-- Keeps legacy rows from earlier migrations referentially valid. This league
-- is disabled and never appears in the Flutter league catalog.
insert into public.leagues (
  id,
  provider,
  provider_id,
  name,
  country,
  is_enabled
)
values ('legacy', 'legacy', 'legacy', 'Legacy', 'Unknown', false)
on conflict (id) do nothing;

create table if not exists public.teams (
  id text primary key,
  provider text not null default 'api_football',
  provider_id text not null,
  name text not null,
  logo_url text not null default '',
  country text,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint teams_id_not_blank check (char_length(btrim(id)) > 0),
  constraint teams_provider_not_blank check (char_length(btrim(provider)) > 0),
  constraint teams_provider_id_not_blank check (char_length(btrim(provider_id)) > 0),
  constraint teams_name_not_blank check (char_length(btrim(name)) > 0),
  constraint teams_provider_identity_unique unique (provider, provider_id)
);

-- Preserve favorite-team values if this migration is applied to an existing
-- database. A trusted football sync can enrich these placeholder rows later.
insert into public.teams (id, provider, provider_id, name)
select distinct
  p.favorite_team_id,
  'legacy',
  p.favorite_team_id,
  'Bilinmeyen takım'
from public.profiles p
where p.favorite_team_id is not null
  and btrim(p.favorite_team_id) <> ''
on conflict (id) do nothing;

alter table public.profiles
  drop constraint if exists profiles_favorite_team_fk;

alter table public.profiles
  add constraint profiles_favorite_team_fk
  foreign key (favorite_team_id)
  references public.teams(id)
  on update cascade
  on delete set null;

create table if not exists public.matches (
  id text primary key,
  provider text not null default 'api_football',
  provider_match_id text not null,
  league_id text not null references public.leagues(id) on update cascade on delete restrict,
  home_team_id text references public.teams(id) on update cascade on delete restrict,
  away_team_id text references public.teams(id) on update cascade on delete restrict,
  status text not null default 'scheduled',
  kickoff_time timestamptz,
  home_score integer,
  away_score integer,
  minute integer,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint matches_id_format check (id ~ '^[0-9]{1,20}$'),
  constraint matches_provider_not_blank check (char_length(btrim(provider)) > 0),
  constraint matches_provider_match_id_format check (provider_match_id ~ '^[0-9]{1,20}$'),
  constraint matches_provider_identity_unique unique (provider, provider_match_id),
  constraint matches_provider_match_id_unique unique (provider_match_id),
  constraint matches_status_valid check (
    status in (
      'scheduled', 'first_half', 'halftime', 'second_half',
      'finished', 'postponed', 'cancelled'
    )
  ),
  constraint matches_score_nonnegative check (
    (home_score is null or home_score >= 0)
    and (away_score is null or away_score >= 0)
  ),
  constraint matches_minute_nonnegative check (minute is null or minute >= 0),
  constraint matches_distinct_teams check (
    home_team_id is null
    or away_team_id is null
    or home_team_id <> away_team_id
  )
);

-- The current football-data Edge Function registers trusted fixtures in
-- match_registry. Mirror those rows into the canonical matches table so chat
-- and notification foreign keys are satisfied before a user opens the room.
create or replace function public.sync_registered_match()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  resolved_league_id text;
  resolved_status text;
begin
  resolved_league_id := case
    when new.league_provider_id = '203' then 'super-lig'
    else 'legacy'
  end;
  resolved_status := case new.status
    when '1H' then 'first_half'
    when 'HT' then 'halftime'
    when 'BT' then 'halftime'
    when '2H' then 'second_half'
    when 'ET' then 'second_half'
    when 'P' then 'second_half'
    when 'FT' then 'finished'
    when 'AET' then 'finished'
    when 'PEN' then 'finished'
    when 'PST' then 'postponed'
    when 'CANC' then 'cancelled'
    when 'ABD' then 'cancelled'
    when 'AWD' then 'cancelled'
    when 'WO' then 'cancelled'
    else 'scheduled'
  end;

  insert into public.matches (
    id,
    provider,
    provider_match_id,
    league_id,
    status,
    kickoff_time,
    updated_at
  ) values (
    new.provider_match_id,
    case when new.league_provider_id = '203' then 'api_football' else 'legacy' end,
    new.provider_match_id,
    resolved_league_id,
    resolved_status,
    new.kickoff_time,
    new.last_seen_at
  )
  on conflict (id) do update
  set league_id = excluded.league_id,
      status = excluded.status,
      kickoff_time = excluded.kickoff_time,
      updated_at = excluded.updated_at;

  return new;
end;
$$;

drop trigger if exists match_registry_sync_match on public.match_registry;
create trigger match_registry_sync_match
after insert or update on public.match_registry
for each row execute function public.sync_registered_match();

-- Backfill rooms/events registered by the previous backend without inventing
-- team data. New provider syncs should populate both team references.
insert into public.matches (
  id,
  provider,
  provider_match_id,
  league_id,
  status,
  kickoff_time,
  updated_at
)
select
  registry.provider_match_id,
  case when registry.league_provider_id = '203' then 'api_football' else 'legacy' end,
  registry.provider_match_id,
  case when registry.league_provider_id = '203' then 'super-lig' else 'legacy' end,
  case registry.status
    when '1H' then 'first_half'
    when 'HT' then 'halftime'
    when 'BT' then 'halftime'
    when '2H' then 'second_half'
    when 'ET' then 'second_half'
    when 'P' then 'second_half'
    when 'FT' then 'finished'
    when 'AET' then 'finished'
    when 'PEN' then 'finished'
    when 'PST' then 'postponed'
    when 'CANC' then 'cancelled'
    when 'ABD' then 'cancelled'
    when 'AWD' then 'cancelled'
    when 'WO' then 'cancelled'
    else 'scheduled'
  end,
  registry.kickoff_time,
  registry.last_seen_at
from public.match_registry registry
on conflict (id) do nothing;

alter table public.messages
  drop constraint if exists messages_registered_match_fk;

alter table public.messages
  drop constraint if exists messages_match_fk;

alter table public.messages
  add constraint messages_match_fk
  foreign key (match_id)
  references public.matches(provider_match_id)
  on update cascade
  on delete restrict;

alter table public.notification_preferences
  drop constraint if exists notification_preferences_registered_match_fk;

alter table public.notification_preferences
  drop constraint if exists notification_preferences_match_fk;

alter table public.notification_preferences
  add constraint notification_preferences_match_fk
  foreign key (match_id)
  references public.matches(provider_match_id)
  on update cascade
  on delete cascade;

alter table public.football_events
  drop constraint if exists football_events_registered_match_fk;

alter table public.football_events
  drop constraint if exists football_events_match_fk;

alter table public.football_events
  add constraint football_events_match_fk
  foreign key (provider_match_id)
  references public.matches(provider_match_id)
  on update cascade
  on delete cascade;

create table if not exists public.match_events (
  id uuid primary key default gen_random_uuid(),
  match_id text not null references public.matches(provider_match_id) on update cascade on delete cascade,
  provider text not null default 'api_football',
  provider_event_id text not null,
  event_type text not null,
  team_id text references public.teams(id) on update cascade on delete set null,
  player text,
  related_player text,
  minute integer not null default 0,
  extra_minute integer,
  occurred_at timestamptz not null,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint match_events_provider_not_blank check (char_length(btrim(provider)) > 0),
  constraint match_events_provider_event_id_not_blank check (
    char_length(btrim(provider_event_id)) > 0
  ),
  constraint match_events_type_valid check (
    event_type in (
      'goal', 'yellow_card', 'red_card', 'substitution',
      'var_review', 'penalty', 'own_goal'
    )
  ),
  constraint match_events_minute_nonnegative check (minute >= 0),
  constraint match_events_extra_minute_nonnegative check (
    extra_minute is null or extra_minute >= 0
  ),
  constraint match_events_provider_dedupe_unique unique (
    match_id,
    provider,
    event_type,
    provider_event_id
  )
);

create index if not exists matches_league_kickoff_idx
  on public.matches (league_id, kickoff_time);

create index if not exists match_events_match_occurred_idx
  on public.match_events (match_id, occurred_at desc, id desc);

-- Existing indexes cover messages(match_id, created_at) and the stable
-- created_at/id cursor. Repeating them here makes the expected query shape
-- explicit while remaining safe on partially prepared environments.
create index if not exists messages_match_created_at_idx
  on public.messages (match_id, created_at desc)
  where deleted_at is null;

create index if not exists messages_match_cursor_idx
  on public.messages (match_id, created_at desc, id desc)
  where deleted_at is null;

drop trigger if exists leagues_set_updated_at on public.leagues;
create trigger leagues_set_updated_at
before update on public.leagues
for each row execute function public.set_updated_at();

drop trigger if exists teams_set_updated_at on public.teams;
create trigger teams_set_updated_at
before update on public.teams
for each row execute function public.set_updated_at();

drop trigger if exists matches_set_updated_at on public.matches;
create trigger matches_set_updated_at
before update on public.matches
for each row execute function public.set_updated_at();

drop trigger if exists match_events_set_updated_at on public.match_events;
create trigger match_events_set_updated_at
before update on public.match_events
for each row execute function public.set_updated_at();

-- RLS is enabled now so these server-owned football tables are not exposed by
-- accident. Read/write policies will be reviewed in the dedicated RLS stage.
alter table public.leagues enable row level security;
alter table public.teams enable row level security;
alter table public.matches enable row level security;
alter table public.match_events enable row level security;

-- Replaces the original trigger function with race-safe username collision
-- mapping. A requested duplicate username aborts signup with a stable error;
-- accounts without a username receive a UUID-derived collision-free value.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_username text;
  generated_username text;
  resolved_display_name text;
begin
  requested_username := lower(trim(coalesce(new.raw_user_meta_data ->> 'username', '')));

  if requested_username = '' then
    generated_username := 'user_' || substr(replace(new.id::text, '-', ''), 1, 12);
  else
    if requested_username !~ '^[a-z0-9_]{3,20}$' then
      raise exception using errcode = '23514', message = 'username_invalid';
    end if;
    generated_username := requested_username;
  end if;

  resolved_display_name := trim(coalesce(
    nullif(new.raw_user_meta_data ->> 'display_name', ''),
    nullif(new.raw_user_meta_data ->> 'full_name', ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    generated_username
  ));

  begin
    insert into public.profiles (
      id,
      username,
      display_name,
      avatar_url,
      subscription_tier,
      favorite_team_id
    ) values (
      new.id,
      generated_username,
      resolved_display_name,
      new.raw_user_meta_data ->> 'avatar_url',
      'free',
      null
    );
  exception
    when unique_violation then
      raise exception using errcode = '23505', message = 'username_already_exists';
  end;

  return new;
end;
$$;
