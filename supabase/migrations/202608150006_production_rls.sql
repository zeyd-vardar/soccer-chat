-- Authoritative client access model for the MVP. The Flutter application uses
-- only the anon key; service_role is reserved for trusted server components.

alter table public.profiles enable row level security;
alter table public.messages enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.user_devices enable row level security;
alter table public.leagues enable row level security;
alter table public.teams enable row level security;
alter table public.matches enable row level security;
alter table public.match_events enable row level security;
alter table public.chat_rate_limits enable row level security;
alter table public.football_events enable row level security;
alter table public.notification_deliveries enable row level security;
alter table public.match_registry enable row level security;
alter table public.football_api_cache enable row level security;

-- Remove every pre-existing policy from the managed tables before installing
-- this authoritative policy set. This prevents an older permissive policy from
-- continuing to grant access because PostgreSQL combines permissive policies
-- with OR semantics.
do $$
declare
  policy_row record;
begin
  for policy_row in
    select schemaname, tablename, policyname
    from pg_catalog.pg_policies
    where schemaname = 'public'
      and tablename in (
        'profiles',
        'messages',
        'notification_preferences',
        'user_devices',
        'leagues',
        'teams',
        'matches',
        'match_events',
        'chat_rate_limits',
        'football_events',
        'notification_deliveries',
        'match_registry',
        'football_api_cache'
      )
  loop
    execute format(
      'drop policy %I on %I.%I',
      policy_row.policyname,
      policy_row.schemaname,
      policy_row.tablename
    );
  end loop;
end;
$$;

-- Start from no client privileges. RLS does not replace SQL grants: both must
-- allow an operation, so explicit grants below form a second security layer.
revoke all privileges on table public.profiles from public, anon, authenticated;
revoke all privileges on table public.messages from public, anon, authenticated;
revoke all privileges on table public.notification_preferences from public, anon, authenticated;
revoke all privileges on table public.user_devices from public, anon, authenticated;
revoke all privileges on table public.leagues from public, anon, authenticated;
revoke all privileges on table public.teams from public, anon, authenticated;
revoke all privileges on table public.matches from public, anon, authenticated;
revoke all privileges on table public.match_events from public, anon, authenticated;
revoke all privileges on table public.chat_rate_limits from public, anon, authenticated;
revoke all privileges on table public.football_events from public, anon, authenticated;
revoke all privileges on table public.notification_deliveries from public, anon, authenticated;
revoke all privileges on table public.match_registry from public, anon, authenticated;
revoke all privileges on table public.football_api_cache from public, anon, authenticated;

-- Profiles are public to signed-in users because chat renders username/avatar.
-- Column-level UPDATE prevents clients from changing id, subscription_tier or
-- timestamps even when the row-owner policy succeeds.
grant select on table public.profiles to authenticated;
grant update (username, display_name, avatar_url, favorite_team_id)
  on table public.profiles to authenticated;

create policy profiles_authenticated_read
on public.profiles
for select
to authenticated
using (true);

create policy profiles_owner_update
on public.profiles
for update
to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

-- Message history is readable by authenticated users. Direct mutations remain
-- revoked: inserts must use send_match_message(), which derives user_id from
-- auth.uid(), validates the trusted match FK and enforces server cooldown.
grant select on table public.messages to authenticated;

create policy messages_authenticated_read_active
on public.messages
for select
to authenticated
using (deleted_at is null);

-- A user owns exactly their own match preferences. The client-supplied user_id
-- is checked on both INSERT and UPDATE, including the upsert code path.
grant select, insert, update, delete
  on table public.notification_preferences to authenticated;

create policy notification_preferences_owner_select
on public.notification_preferences
for select
to authenticated
using ((select auth.uid()) = user_id);

create policy notification_preferences_owner_insert
on public.notification_preferences
for insert
to authenticated
with check ((select auth.uid()) = user_id);

create policy notification_preferences_owner_update
on public.notification_preferences
for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

create policy notification_preferences_owner_delete
on public.notification_preferences
for delete
to authenticated
using ((select auth.uid()) = user_id);

-- Device token insertion/update stays behind register_device_token(), which
-- derives ownership from auth.uid(). Clients may only inspect and remove their
-- own registered devices.
grant select, delete on table public.user_devices to authenticated;

create policy user_devices_owner_select
on public.user_devices
for select
to authenticated
using ((select auth.uid()) = user_id);

create policy user_devices_owner_delete
on public.user_devices
for delete
to authenticated
using ((select auth.uid()) = user_id);

-- Do not let a caller take ownership of an existing token merely by knowing
-- its value. Normal logout removes the old row before another account can
-- register the device. A stale conflicting row is handled server-side.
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
  affected_rows integer;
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
    set platform = excluded.platform,
        last_active_at = timezone('utc', now())
    where public.user_devices.user_id = requesting_user;

  get diagnostics affected_rows = row_count;
  if affected_rows <> 1 then
    raise exception using errcode = '42501', message = 'device_token_owned_by_another_user';
  end if;
end;
$$;

-- Football catalog data is server-owned. Signed-in clients may read it, while
-- all INSERT/UPDATE/DELETE operations remain unavailable to client roles.
grant select on table public.leagues to authenticated;
grant select on table public.teams to authenticated;
grant select on table public.matches to authenticated;
grant select on table public.match_events to authenticated;

create policy leagues_authenticated_read
on public.leagues
for select
to authenticated
using (true);

create policy teams_authenticated_read
on public.teams
for select
to authenticated
using (true);

create policy matches_authenticated_read
on public.matches
for select
to authenticated
using (true);

create policy match_events_authenticated_read
on public.match_events
for select
to authenticated
using (true);

-- Trusted backend/ingestion access. service_role bypasses RLS in Supabase, but
-- explicit grants document and preserve the intended server-only operations.
grant all privileges on table public.profiles to service_role;
grant all privileges on table public.messages to service_role;
grant all privileges on table public.notification_preferences to service_role;
grant all privileges on table public.user_devices to service_role;
grant all privileges on table public.leagues to service_role;
grant all privileges on table public.teams to service_role;
grant all privileges on table public.matches to service_role;
grant all privileges on table public.match_events to service_role;
grant all privileges on table public.chat_rate_limits to service_role;
grant all privileges on table public.football_events to service_role;
grant all privileges on table public.notification_deliveries to service_role;
grant all privileges on table public.match_registry to service_role;
grant all privileges on table public.football_api_cache to service_role;

-- Restrict every security-definer entry point to its intended caller. Trigger
-- functions are not callable by Flutter; only PostgreSQL triggers execute them.
revoke execute on all functions in schema public from public, anon, authenticated;
alter default privileges in schema public
  revoke execute on functions from public, anon, authenticated;

revoke all on function public.send_match_message(text, text) from public, anon;
grant execute on function public.send_match_message(text, text) to authenticated, service_role;

revoke all on function public.register_device_token(text, text) from public, anon;
grant execute on function public.register_device_token(text, text) to authenticated, service_role;

revoke all on function public.claim_notification_delivery(uuid, uuid) from public, anon, authenticated;
grant execute on function public.claim_notification_delivery(uuid, uuid) to service_role;

revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.sync_registered_match() from public, anon, authenticated;
revoke all on function public.set_updated_at() from public, anon, authenticated;
