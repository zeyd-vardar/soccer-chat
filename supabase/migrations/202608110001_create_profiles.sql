create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null,
  display_name text not null default '',
  avatar_url text,
  subscription_tier text not null default 'free',
  favorite_team_id text default null,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint profiles_username_format check (username ~ '^[A-Za-z0-9_]{3,20}$'),
  constraint profiles_subscription_tier check (subscription_tier in ('free', 'premium'))
);

create unique index if not exists profiles_username_unique_ci
  on public.profiles (lower(username));

alter table public.profiles enable row level security;

-- Profile owners may edit public presentation fields, but cannot promote their
-- own subscription tier or change ownership/timestamps from the client.
revoke update on public.profiles from authenticated;
grant update (username, display_name, avatar_url, favorite_team_id)
  on public.profiles to authenticated;

create policy "Authenticated users can read public profiles"
  on public.profiles
  for select
  to authenticated
  using (true);

create policy "Users can update their own profile"
  on public.profiles
  for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = timezone('utc', now());
  return new;
end;
$$;

create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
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
    if exists (
      select 1 from public.profiles
      where lower(username) = requested_username
    ) then
      raise exception using errcode = '23505', message = 'username_already_exists';
    end if;
    generated_username := requested_username;
  end if;

  resolved_display_name := trim(coalesce(
    new.raw_user_meta_data ->> 'display_name',
    new.raw_user_meta_data ->> 'full_name',
    split_part(coalesce(new.email, ''), '@', 1),
    generated_username
  ));

  if resolved_display_name = '' then
    resolved_display_name := generated_username;
  end if;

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

  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();
