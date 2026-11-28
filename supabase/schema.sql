-- Uni-versal — Supabase schema
-- Paste this whole file into Supabase Dashboard → SQL Editor → Run.
-- Safe to re-run: it uses IF NOT EXISTS / OR REPLACE / DROP POLICY IF EXISTS.

-- ───────────────────────────── Profiles & roles ─────────────────────────────
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text,
  role        text not null default 'student' check (role in ('student', 'admin')),
  created_at  timestamptz not null default now()
);

-- Every sign-up gets a 'student' profile. Admins are promoted by hand:
--   update public.profiles set role = 'admin' where id = (select id from auth.users where email = 'you@example.com');
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, new.raw_user_meta_data ->> 'full_name')
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- ─────────────────────────────── Universities ───────────────────────────────
create table if not exists public.universities (
  id               uuid primary key default gen_random_uuid(),
  -- Stable key the crawler matches on. Never changed by admin edits, so a
  -- renamed record is still recognised on the next crawl.
  crawl_key        text unique,
  hec_id           text,
  name             text not null,
  city             text not null check (city in ('Islamabad', 'Lahore', 'Multan')),
  sector           text check (sector in ('Public', 'Private')),
  address          text,
  website          text,
  image_url        text,
  maps_query       text,
  scholarships     text,
  status           text not null default 'pending' check (status in ('pending', 'approved')),
  locked           boolean not null default false,   -- admin edited → crawler leaves it alone
  deleted_at       timestamptz,                      -- admin removed → crawler never re-adds
  source_url       text,
  last_crawled_at  timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create index if not exists universities_city_idx on public.universities (city) where deleted_at is null;

-- ───────────────────────────────── Programs ─────────────────────────────────
create table if not exists public.programs (
  id                    uuid primary key default gen_random_uuid(),
  crawl_key             text unique,
  university_id         uuid not null references public.universities(id) on delete cascade,
  name                  text not null,
  level                 text not null check (level in ('UG', 'MS')),
  discipline            text,
  duration              text,
  eligibility           text,
  curriculum            jsonb not null default '[]'::jsonb,
  fee_per_semester_pkr  integer check (fee_per_semester_pkr is null or fee_per_semester_pkr > 0),
  fee_raw               text,
  admission_open        date,
  admission_deadline    date,
  expected_opening      text,
  scholarships          text,
  status                text not null default 'pending' check (status in ('pending', 'approved')),
  locked                boolean not null default false,
  deleted_at            timestamptz,
  source_url            text,
  last_crawled_at       timestamptz,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  check (admission_deadline is null or admission_open is null or admission_deadline >= admission_open)
);

create index if not exists programs_university_idx on public.programs (university_id) where deleted_at is null;

-- updated_at bookkeeping
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;

drop trigger if exists universities_touch on public.universities;
create trigger universities_touch before update on public.universities
  for each row execute function public.touch_updated_at();
drop trigger if exists programs_touch on public.programs;
create trigger programs_touch before update on public.programs
  for each row execute function public.touch_updated_at();

-- ─────────────────────────── Row level security ─────────────────────────────
alter table public.profiles     enable row level security;
alter table public.universities enable row level security;
alter table public.programs     enable row level security;

drop policy if exists "read own profile" on public.profiles;
create policy "read own profile" on public.profiles
  for select using (id = auth.uid() or public.is_admin());
-- No insert/update policy: users can't change their own role.

drop policy if exists "public reads approved universities" on public.universities;
create policy "public reads approved universities" on public.universities
  for select using ((status = 'approved' and deleted_at is null) or public.is_admin());

drop policy if exists "admin updates universities" on public.universities;
create policy "admin updates universities" on public.universities
  for update using (public.is_admin()) with check (public.is_admin());

drop policy if exists "public reads approved programs" on public.programs;
create policy "public reads approved programs" on public.programs
  for select using (
    (status = 'approved' and deleted_at is null
      and exists (select 1 from public.universities u
                  where u.id = university_id and u.status = 'approved' and u.deleted_at is null))
    or public.is_admin()
  );

drop policy if exists "admin updates programs" on public.programs;
create policy "admin updates programs" on public.programs
  for update using (public.is_admin()) with check (public.is_admin());

-- No insert/delete policies for app users. The crawler uses the service-role
-- key (bypasses RLS). Admin "remove" is a soft delete via UPDATE deleted_at.

-- ─────────────────────────────── Read views ─────────────────────────────────
-- security_invoker = true → the views obey the caller's RLS above.

create or replace view public.university_cards with (security_invoker = true) as
select
  u.*,
  coalesce(p.program_count, 0) as program_count,
  p.min_fee_ug,
  p.min_fee_ms
from public.universities u
left join lateral (
  select
    count(*)::int as program_count,
    min(fee_per_semester_pkr) filter (where level = 'UG') as min_fee_ug,
    min(fee_per_semester_pkr) filter (where level = 'MS') as min_fee_ms
  from public.programs pr
  where pr.university_id = u.id and pr.deleted_at is null and pr.status = 'approved'
) p on true
where u.deleted_at is null;

create or replace view public.program_search with (security_invoker = true) as
select
  pr.*,
  u.name as university_name,
  u.city as university_city
from public.programs pr
join public.universities u on u.id = pr.university_id
where pr.deleted_at is null and u.deleted_at is null;

grant select on public.university_cards to anon, authenticated;
grant select on public.program_search  to anon, authenticated;
