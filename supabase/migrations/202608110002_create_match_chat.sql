create extension if not exists pgcrypto;

create table public.chat_rate_limits (
  subscription_tier text primary key,
  cooldown_seconds integer not null check (cooldown_seconds between 1 and 3600)
);

insert into public.chat_rate_limits (subscription_tier, cooldown_seconds)
values ('free', 30), ('premium', 5);

revoke all on public.chat_rate_limits from anon, authenticated;

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  match_id text not null,
  user_id uuid not null references public.profiles(id) on delete cascade,
  content text not null,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  deleted_at timestamptz,
  constraint messages_match_id_format check (match_id ~ '^[0-9]{1,20}$'),
  constraint messages_content_length check (
    char_length(btrim(content)) between 1 and 300
  )
);

create index messages_match_created_at_idx
  on public.messages (match_id, created_at desc)
  where deleted_at is null;

create index messages_user_created_at_idx
  on public.messages (user_id, created_at desc);

create trigger messages_set_updated_at
before update on public.messages
for each row execute function public.set_updated_at();

alter table public.messages enable row level security;

revoke insert, update, delete on public.messages from anon, authenticated;
grant select on public.messages to authenticated;

create policy "Authenticated users can read active match messages"
  on public.messages
  for select
  to authenticated
  using (deleted_at is null);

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

  -- Serializes concurrent sends from the same user so parallel requests cannot
  -- bypass the database cooldown check.
  perform pg_advisory_xact_lock(hashtextextended(requesting_user::text, 0));

  select p.subscription_tier, r.cooldown_seconds
    into user_tier, cooldown_seconds
    from public.profiles p
    join public.chat_rate_limits r
      on r.subscription_tier = p.subscription_tier
    where p.id = requesting_user;

  if user_tier is null then
    raise exception using errcode = '42501', message = 'profile_required';
  end if;

  select max(created_at)
    into last_sent_at
    from public.messages
    where user_id = requesting_user;

  if last_sent_at is not null
     and last_sent_at + make_interval(secs => cooldown_seconds) > timezone('utc', now()) then
    remaining_seconds := ceil(extract(epoch from (
      last_sent_at + make_interval(secs => cooldown_seconds) - timezone('utc', now())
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

revoke all on function public.send_match_message(text, text) from public;
grant execute on function public.send_match_message(text, text) to authenticated;

alter publication supabase_realtime add table public.messages;
