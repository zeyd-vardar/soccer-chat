-- Final server-authoritative chat write path. Flutter never inserts directly
-- into messages and never supplies user_id, tier or cooldown values.

create or replace function public.send_match_message(
  p_match_id text,
  p_content text
)
returns setof public.messages
language plpgsql
security definer
set search_path = ''
as $$
declare
  requesting_user uuid := (select auth.uid());
  normalized_content text := btrim(p_content);
  user_tier text;
  cooldown_seconds integer;
  last_sent_at timestamptz;
  remaining_seconds integer;
  url_count integer;
  inserted_message public.messages;
begin
  if requesting_user is null then
    raise exception using errcode = '42501', message = 'authentication_required';
  end if;

  if p_match_id is null or p_match_id !~ '^[0-9]{1,20}$' then
    raise exception using errcode = '22023', message = 'match_id_invalid';
  end if;

  if not exists (
    select 1
    from public.matches match_row
    where match_row.provider_match_id = p_match_id
  ) then
    raise exception using errcode = '22023', message = 'match_not_registered';
  end if;

  if normalized_content is null
     or char_length(normalized_content) < 1
     or char_length(normalized_content) > 300 then
    raise exception using errcode = '22023', message = 'message_invalid';
  end if;

  select count(*)::integer
  into url_count
  from regexp_matches(normalized_content, '(https?://|www\.)', 'gi');

  if url_count > 2 then
    raise exception using errcode = '22023', message = 'message_url_spam';
  end if;

  -- Concurrent requests from one account share the same transaction lock, so
  -- parallel REST/RPC calls cannot both pass the cooldown check.
  perform pg_advisory_xact_lock(hashtextextended(requesting_user::text, 0));

  select profile.subscription_tier, rate.cooldown_seconds
  into user_tier, cooldown_seconds
  from public.profiles profile
  join public.chat_rate_limits rate
    on rate.subscription_tier = profile.subscription_tier
  where profile.id = requesting_user;

  if user_tier is null or cooldown_seconds is null then
    raise exception using errcode = '42501', message = 'profile_required';
  end if;

  select max(message.created_at)
  into last_sent_at
  from public.messages message
  where message.user_id = requesting_user;

  if last_sent_at is not null
     and last_sent_at + make_interval(secs => cooldown_seconds) > timezone('utc', now()) then
    remaining_seconds := ceil(extract(epoch from (
      last_sent_at
      + make_interval(secs => cooldown_seconds)
      - timezone('utc', now())
    )))::integer;
    raise exception using
      errcode = 'P0001',
      message = 'chat_cooldown:' || greatest(remaining_seconds, 1)::text;
  end if;

  insert into public.messages (match_id, user_id, content)
  values (p_match_id, requesting_user, normalized_content)
  returning * into inserted_message;

  return next inserted_message;
end;
$$;

revoke all on function public.send_match_message(text, text)
  from public, anon;
grant execute on function public.send_match_message(text, text)
  to authenticated, service_role;

create index if not exists messages_match_cursor_idx
  on public.messages (match_id, created_at desc, id desc)
  where deleted_at is null;

create index if not exists messages_user_created_at_idx
  on public.messages (user_id, created_at desc);

-- INSERT payloads are sufficient for chat; no replica-identity expansion is
-- needed. Add the table only when it is not already in the publication.
do $$
begin
  if not exists (
    select 1
    from pg_catalog.pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end;
$$;
