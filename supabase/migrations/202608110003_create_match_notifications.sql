create table public.notification_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  match_id text not null,
  goal_enabled boolean not null default false,
  yellow_card_enabled boolean not null default false,
  red_card_enabled boolean not null default false,
  substitution_enabled boolean not null default false,
  match_start_enabled boolean not null default false,
  halftime_enabled boolean not null default false,
  fulltime_enabled boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint notification_preferences_match_id_format
    check (match_id ~ '^[0-9]{1,20}$'),
  constraint notification_preferences_user_match_unique unique (user_id, match_id)
);

create index notification_preferences_match_idx
  on public.notification_preferences (match_id);

create trigger notification_preferences_set_updated_at
before update on public.notification_preferences
for each row execute function public.set_updated_at();

alter table public.notification_preferences enable row level security;

create policy "Users can read their notification preferences"
  on public.notification_preferences for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can insert their notification preferences"
  on public.notification_preferences for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update their notification preferences"
  on public.notification_preferences for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can delete their notification preferences"
  on public.notification_preferences for delete to authenticated
  using ((select auth.uid()) = user_id);

create table public.user_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  fcm_token text not null unique,
  platform text not null check (platform in ('ios', 'android')),
  created_at timestamptz not null default timezone('utc', now()),
  last_active_at timestamptz not null default timezone('utc', now())
);

create index user_devices_user_idx on public.user_devices (user_id);

alter table public.user_devices enable row level security;
revoke insert, update on public.user_devices from anon, authenticated;

create policy "Users can read their devices"
  on public.user_devices for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can remove their devices"
  on public.user_devices for delete to authenticated
  using ((select auth.uid()) = user_id);

create or replace function public.register_device_token(
  p_fcm_token text,
  p_platform text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  requesting_user uuid := (select auth.uid());
begin
  if requesting_user is null then
    raise exception using errcode = '42501', message = 'authentication_required';
  end if;
  if p_fcm_token is null or char_length(btrim(p_fcm_token)) < 20 then
    raise exception using errcode = '22023', message = 'fcm_token_invalid';
  end if;
  if p_platform not in ('ios', 'android') then
    raise exception using errcode = '22023', message = 'platform_invalid';
  end if;

  insert into public.user_devices (user_id, fcm_token, platform)
  values (requesting_user, btrim(p_fcm_token), p_platform)
  on conflict (fcm_token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        last_active_at = timezone('utc', now());
end;
$$;

revoke all on function public.register_device_token(text, text) from public;
grant execute on function public.register_device_token(text, text) to authenticated;

create table public.football_events (
  id uuid primary key default gen_random_uuid(),
  provider_match_id text not null,
  provider_event_id text not null,
  event_type text not null check (
    event_type in (
      'goal', 'yellow_card', 'red_card', 'substitution',
      'match_start', 'halftime', 'fulltime'
    )
  ),
  payload jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null,
  created_at timestamptz not null default timezone('utc', now()),
  constraint football_events_dedupe_unique unique (
    provider_match_id,
    event_type,
    provider_event_id
  )
);

create index football_events_match_created_idx
  on public.football_events (provider_match_id, created_at desc);

alter table public.football_events enable row level security;
revoke all on public.football_events from anon, authenticated;

create table public.notification_deliveries (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.football_events(id) on delete cascade,
  user_device_id uuid not null references public.user_devices(id) on delete cascade,
  status text not null default 'claimed' check (status in ('claimed', 'sent', 'failed')),
  claimed_at timestamptz not null default timezone('utc', now()),
  completed_at timestamptz,
  error_message text,
  constraint notification_deliveries_event_device_unique
    unique (event_id, user_device_id)
);

create index notification_deliveries_event_idx
  on public.notification_deliveries (event_id);

alter table public.notification_deliveries enable row level security;
revoke all on public.notification_deliveries from anon, authenticated;

create or replace function public.claim_notification_delivery(
  p_event_id uuid,
  p_device_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  inserted_count integer;
begin
  insert into public.notification_deliveries (event_id, user_device_id)
  values (p_event_id, p_device_id)
  on conflict (event_id, user_device_id) do nothing;
  get diagnostics inserted_count = row_count;
  return inserted_count = 1;
end;
$$;

revoke all on function public.claim_notification_delivery(uuid, uuid) from public;
grant execute on function public.claim_notification_delivery(uuid, uuid) to service_role;
