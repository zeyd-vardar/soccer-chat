-- Guest sessions use the anon role and remain strictly read-only. No write
-- grants or policies are added here.
grant select (id, username, avatar_url) on table public.profiles to anon;
grant select (id, match_id, user_id, content, created_at, deleted_at)
  on table public.messages to anon;
grant select on table public.leagues to anon;
grant select on table public.teams to anon;
grant select on table public.matches to anon;
grant select on table public.match_events to anon;

create policy profiles_guest_public_read
on public.profiles
for select
to anon
using (true);

create policy messages_guest_read_active
on public.messages
for select
to anon
using (deleted_at is null);

create policy leagues_guest_read
on public.leagues for select to anon using (is_enabled = true);

create policy teams_guest_read
on public.teams for select to anon using (true);

create policy matches_guest_read
on public.matches for select to anon using (true);

create policy match_events_guest_read
on public.match_events for select to anon using (true);

-- Realtime SELECT authorization follows the same RLS policies. The anon role
-- still has no INSERT/UPDATE/DELETE privilege on any table above.
