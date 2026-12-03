-- =============================================================================
-- HIGH NOON CHAOS — PostgreSQL Schema, Triggers, Indexes & Anti-Cheat RLS
-- Ready to paste and run in the SQL Editor (idempotent & safe on existing DBs).
-- =============================================================================

create extension if not exists pgcrypto;

-- -----------------------------------------------------------------------------
-- 1. PROFILES TABLE (1:1 with auth.users, strict unique username & cloud save)
-- -----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null,
  favorite_character_id text not null default 'arturo_morgan',
  favorite_character_name text not null default 'Arthur Morgan',
  survival_character_id text not null default 'arturo_morgan',
  survival_character_name text not null default 'Arthur Morgan',
  survival_run_max_level integer not null default 1 check (survival_run_max_level >= 1),
  best_survival_seconds numeric(10, 2) not null default 0 check (best_survival_seconds >= 0),
  best_run_kills integer not null default 0 check (best_run_kills >= 0),
  best_player_level integer not null default 1 check (best_player_level >= 1),
  total_kills bigint not null default 0 check (total_kills >= 0),
  total_coins bigint not null default 0 check (total_coins >= 0),
  total_runs integer not null default 0 check (total_runs >= 0),
  total_victories integer not null default 0 check (total_victories >= 0),
  total_gold_earned bigint not null default 0 check (total_gold_earned >= 0),
  total_tokens_earned integer not null default 0 check (total_tokens_earned >= 0),
  total_bosses_defeated integer not null default 0 check (total_bosses_defeated >= 0),
  total_weapons_evolved integer not null default 0 check (total_weapons_evolved >= 0),
  unlocked_characters_count integer not null default 1 check (unlocked_characters_count between 1 and 29),
  achievements_unlocked_count integer not null default 0 check (achievements_unlocked_count >= 0),
  cloud_save_data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  constraint profiles_username_exact_unique unique (username),
  constraint profiles_username_length_chk check (char_length(btrim(username)) between 3 and 24),
  constraint profiles_username_chars_chk check (username ~ '^[A-Za-z0-9_.-]+$')
);

-- Safe migrations if upgrading from an earlier schema run
alter table public.profiles
  add column if not exists survival_character_id text not null default 'arturo_morgan',
  add column if not exists survival_character_name text not null default 'Arthur Morgan',
  add column if not exists survival_run_max_level integer not null default 1,
  add column if not exists total_coins bigint not null default 0,
  add column if not exists cloud_save_data jsonb not null default '{}'::jsonb;

-- Strict case-insensitive uniqueness: "Outlaw" and "outlaw" are NEVER both allowed
create unique index if not exists profiles_username_lower_uidx
  on public.profiles (lower(username));

-- -----------------------------------------------------------------------------
-- 2. MATCH RUNS TABLE (per-duel audit & history linked to auth.users)
-- -----------------------------------------------------------------------------
create table if not exists public.match_runs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  character_id text not null default 'arturo_morgan',
  character_name text not null default 'Arthur Morgan',
  survival_seconds numeric(10, 2) not null default 0 check (survival_seconds >= 0),
  kills integer not null default 0 check (kills >= 0),
  player_level integer not null default 1 check (player_level >= 1),
  gold_earned integer not null default 0 check (gold_earned >= 0),
  tokens_earned integer not null default 0 check (tokens_earned >= 0),
  bosses_defeated integer not null default 0 check (bosses_defeated >= 0),
  weapons_evolved integer not null default 0 check (weapons_evolved >= 0),
  victory boolean not null default false,
  voluntary_retreat boolean not null default false,
  created_at timestamptz not null default timezone('utc', now())
);

-- -----------------------------------------------------------------------------
-- 3. INDEXES FOR FAST GLOBAL TOP 50 LEADERBOARD (SUPERVIVENCIA, BAJAS, MONEDAS)
-- -----------------------------------------------------------------------------
create index if not exists profiles_ranking_survival_idx
  on public.profiles (best_survival_seconds desc, survival_run_max_level desc, total_kills desc);

create index if not exists profiles_ranking_kills_idx
  on public.profiles (total_kills desc, best_survival_seconds desc);

create index if not exists profiles_ranking_coins_idx
  on public.profiles (total_coins desc, total_gold_earned desc);

create index if not exists match_runs_user_history_idx
  on public.match_runs (user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 4. AUTOMATIC UPDATED_AT & STRICT UNIQUE USERNAME PROFILE CREATION TRIGGERS
-- -----------------------------------------------------------------------------
create or replace function public.set_profiles_updated_at()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.updated_at := timezone('utc', now());
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row
  execute function public.set_profiles_updated_at();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  explicit_username text;
  clean_username text;
begin
  explicit_username := nullif(btrim(new.raw_user_meta_data ->> 'username'), '');

  if explicit_username is not null then
    clean_username := regexp_replace(explicit_username, '[^A-Za-z0-9_.-]', '', 'g');
    if char_length(clean_username) < 3 or char_length(clean_username) > 24 then
      raise exception 'HNC-AUTH-001';
    end if;

    -- Strictly forbid duplicate usernames (case-insensitive)
    if exists (
      select 1 from public.profiles p where lower(p.username) = lower(clean_username)
    ) then
      raise exception 'HNC-AUTH-004';
    end if;
  else
    -- Fallback only when created without metadata: deterministic unique id handle
    clean_username := 'vaquero_' || substr(replace(new.id::text, '-', ''), 1, 10);
  end if;

  insert into public.profiles (id, username)
  values (new.id, clean_username);

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function public.handle_new_user();

-- -----------------------------------------------------------------------------
-- 5. TRANSACTIONAL SERVER-ONLY RUN RECORDING RPC
--    Tracks exact character & max level achieved in the player's best survival run,
--    plus cumulative kills and coins for the 3 Global Rankings.
-- -----------------------------------------------------------------------------
create or replace function public.record_verified_run(
  p_user_id uuid,
  p_character_id text,
  p_character_name text,
  p_survival_seconds numeric,
  p_kills integer,
  p_player_level integer,
  p_gold_earned integer,
  p_tokens_earned integer,
  p_bosses_defeated integer default 0,
  p_weapons_evolved integer default 0,
  p_victory boolean default false,
  p_voluntary_retreat boolean default false,
  p_unlocked_characters_count integer default 1,
  p_achievements_unlocked_count integer default 0,
  p_total_wallet_coins bigint default null,
  p_cloud_save_data jsonb default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_run_id uuid;
  v_profile public.profiles;
  v_rank bigint;
  v_clean_char_id text;
  v_clean_char_name text;
  v_clean_survival numeric;
  v_clean_level integer;
  v_clean_kills integer;
  v_clean_gold integer;
begin
  v_clean_char_id := coalesce(nullif(btrim(p_character_id), ''), 'arturo_morgan');
  v_clean_char_name := coalesce(nullif(btrim(p_character_name), ''), 'Arthur Morgan');
  v_clean_survival := greatest(coalesce(p_survival_seconds, 0), 0);
  v_clean_level := greatest(coalesce(p_player_level, 1), 1);
  v_clean_kills := greatest(coalesce(p_kills, 0), 0);
  v_clean_gold := greatest(coalesce(p_gold_earned, 0), 0);

  insert into public.match_runs (
    user_id,
    character_id,
    character_name,
    survival_seconds,
    kills,
    player_level,
    gold_earned,
    tokens_earned,
    bosses_defeated,
    weapons_evolved,
    victory,
    voluntary_retreat
  )
  values (
    p_user_id,
    v_clean_char_id,
    v_clean_char_name,
    v_clean_survival,
    v_clean_kills,
    v_clean_level,
    v_clean_gold,
    greatest(coalesce(p_tokens_earned, 0), 0),
    greatest(coalesce(p_bosses_defeated, 0), 0),
    greatest(coalesce(p_weapons_evolved, 0), 0),
    coalesce(p_victory, false),
    coalesce(p_voluntary_retreat, false)
  )
  returning id into v_run_id;

  update public.profiles
  set
    favorite_character_id = v_clean_char_id,
    favorite_character_name = v_clean_char_name,
    survival_character_id = case
      when v_clean_survival >= best_survival_seconds then v_clean_char_id
      else survival_character_id
    end,
    survival_character_name = case
      when v_clean_survival >= best_survival_seconds then v_clean_char_name
      else survival_character_name
    end,
    survival_run_max_level = case
      when v_clean_survival > best_survival_seconds then v_clean_level
      when v_clean_survival = best_survival_seconds then greatest(survival_run_max_level, v_clean_level)
      else survival_run_max_level
    end,
    best_survival_seconds = greatest(best_survival_seconds, v_clean_survival),
    best_run_kills = greatest(best_run_kills, v_clean_kills),
    best_player_level = greatest(best_player_level, v_clean_level),
    total_kills = total_kills + v_clean_kills,
    total_runs = total_runs + 1,
    total_victories = total_victories + (case when coalesce(p_victory, false) then 1 else 0 end),
    total_gold_earned = total_gold_earned + v_clean_gold,
    total_coins = greatest(
      total_coins + v_clean_gold,
      coalesce(p_total_wallet_coins, 0),
      total_gold_earned + v_clean_gold
    ),
    total_tokens_earned = total_tokens_earned + greatest(coalesce(p_tokens_earned, 0), 0),
    total_bosses_defeated = total_bosses_defeated + greatest(coalesce(p_bosses_defeated, 0), 0),
    total_weapons_evolved = total_weapons_evolved + greatest(coalesce(p_weapons_evolved, 0), 0),
    unlocked_characters_count = greatest(
      unlocked_characters_count,
      least(greatest(coalesce(p_unlocked_characters_count, 1), 1), 29)
    ),
    achievements_unlocked_count = greatest(
      achievements_unlocked_count,
      greatest(coalesce(p_achievements_unlocked_count, 0), 0)
    ),
    cloud_save_data = coalesce(p_cloud_save_data, cloud_save_data)
  where id = p_user_id
  returning * into v_profile;

  select count(*) + 1
    into v_rank
    from public.profiles pr
   where pr.best_survival_seconds > v_profile.best_survival_seconds
      or (
        pr.best_survival_seconds = v_profile.best_survival_seconds
        and pr.survival_run_max_level > v_profile.survival_run_max_level
      );

  return jsonb_build_object(
    'run_id', v_run_id,
    'global_rank', v_rank,
    'profile', to_jsonb(v_profile)
  );
end;
$$;

revoke all on function public.record_verified_run(
  uuid, text, text, numeric, integer, integer, integer, integer,
  integer, integer, boolean, boolean, integer, integer, bigint, jsonb
) from public, anon, authenticated;

grant execute on function public.record_verified_run(
  uuid, text, text, numeric, integer, integer, integer, integer,
  integer, integer, boolean, boolean, integer, integer, bigint, jsonb
) to service_role;

-- -----------------------------------------------------------------------------
-- 6. PUBLIC VIEW FOR TOP 50 SURVIVAL LEADERBOARD
-- -----------------------------------------------------------------------------
drop view if exists public.leaderboard_top50;
create view public.leaderboard_top50
with (security_invoker = true) as
select
  row_number() over (
    order by p.best_survival_seconds desc, p.survival_run_max_level desc, p.total_kills desc, p.created_at asc
  )::integer as rank,
  p.id as user_id,
  p.username,
  p.favorite_character_id,
  p.favorite_character_name,
  p.survival_character_id,
  p.survival_character_name,
  p.survival_run_max_level,
  p.best_survival_seconds,
  p.best_run_kills,
  p.best_player_level,
  p.total_kills,
  p.total_coins,
  p.total_runs,
  p.total_victories,
  p.unlocked_characters_count,
  p.achievements_unlocked_count,
  p.updated_at
from public.profiles p
order by p.best_survival_seconds desc, p.survival_run_max_level desc, p.total_kills desc, p.created_at asc
limit 50;

grant select on public.leaderboard_top50 to anon, authenticated, service_role;

-- -----------------------------------------------------------------------------
-- 7. ROW LEVEL SECURITY (RLS) — PUBLIC READ, SERVER-ONLY PROTECTED WRITES
-- -----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.match_runs enable row level security;

drop policy if exists "Public can read profiles for global ranking" on public.profiles;
create policy "Public can read profiles for global ranking"
  on public.profiles
  for select
  to anon, authenticated
  using (true);

drop policy if exists "Public can read verified match runs" on public.match_runs;
create policy "Public can read verified match runs"
  on public.match_runs
  for select
  to anon, authenticated
  using (true);

revoke insert, update, delete on public.profiles from anon, authenticated;
revoke insert, update, delete on public.match_runs from anon, authenticated;
grant select on public.profiles to anon, authenticated;
grant select on public.match_runs to anon, authenticated;
grant all on public.profiles to service_role;
grant all on public.match_runs to service_role;
