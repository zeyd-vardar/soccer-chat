create table public.match_registry (
  provider_match_id text primary key,
  league_provider_id text not null,
  kickoff_time timestamptz,
  status text,
  last_seen_at timestamptz not null default timezone('utc', now()),
  constraint match_registry_id_format check (provider_match_id ~ '^[0-9]{1,20}$')
);

alter table public.match_registry enable row level security;
revoke all on public.match_registry from anon, authenticated;

-- Preserve existing installations before enforcing trusted-room foreign keys.
insert into public.match_registry (provider_match_id, league_provider_id, status)
select distinct match_id, 'legacy', 'unknown' from public.messages
union
select distinct match_id, 'legacy', 'unknown' from public.notification_preferences
union
select distinct provider_match_id, 'legacy', 'unknown' from public.football_events
on conflict (provider_match_id) do nothing;

alter table public.messages
  add constraint messages_registered_match_fk
  foreign key (match_id) references public.match_registry(provider_match_id);

alter table public.notification_preferences
  add constraint notification_preferences_registered_match_fk
  foreign key (match_id) references public.match_registry(provider_match_id);

alter table public.football_events
  add constraint football_events_registered_match_fk
  foreign key (provider_match_id) references public.match_registry(provider_match_id);

create table public.football_api_cache (
  cache_key text primary key,
  response jsonb not null,
  expires_at timestamptz not null,
  created_at timestamptz not null default timezone('utc', now())
);

create index football_api_cache_expiry_idx
  on public.football_api_cache (expires_at);

alter table public.football_api_cache enable row level security;
revoke all on public.football_api_cache from anon, authenticated;

create index messages_match_cursor_idx
  on public.messages (match_id, created_at desc, id desc)
  where deleted_at is null;
