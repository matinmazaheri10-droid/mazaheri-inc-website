-- MAZAHERI INC. initial database schema
-- Run this in Supabase SQL Editor.
-- Public visitors can read published records and submit registration requests.
-- Only users listed in public.admin_users can manage business data.

create extension if not exists pgcrypto;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.coaches (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  headline text,
  bio text,
  specialties text[] not null default '{}',
  qualifications text,
  experience_years integer check (experience_years is null or experience_years >= 0),
  photo_url text,
  is_published boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.venues (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  address text,
  city text,
  map_url text,
  description text,
  photo_url text,
  is_published boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  coach_id uuid references public.coaches(id) on delete set null,
  venue_id uuid references public.venues(id) on delete set null,
  level text,
  duration_minutes integer check (duration_minutes is null or duration_minutes > 0),
  price_amount numeric(12,2) check (price_amount is null or price_amount >= 0),
  currency text not null default 'IRR',
  is_published boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- A class is a reusable listing; each dated occurrence is a session.
create table if not exists public.class_sessions (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  starts_at timestamptz not null,
  ends_at timestamptz,
  capacity integer check (capacity is null or capacity > 0),
  status text not null default 'scheduled'
    check (status in ('scheduled','cancelled','completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or ends_at > starts_at)
);

create table if not exists public.registration_requests (
  id uuid primary key default gen_random_uuid(),
  session_id uuid references public.class_sessions(id) on delete set null,
  class_id uuid references public.classes(id) on delete set null,
  full_name text not null,
  phone text not null,
  note text,
  status text not null default 'pending'
    check (status in ('pending','contacted','confirmed','declined')),
  created_at timestamptz not null default now()
);

create index if not exists classes_published_order_idx
  on public.classes (is_published, display_order);
create index if not exists coaches_published_order_idx
  on public.coaches (is_published, display_order);
create index if not exists venues_published_order_idx
  on public.venues (is_published, display_order);
create index if not exists sessions_start_idx
  on public.class_sessions (starts_at);
create index if not exists registration_requests_created_idx
  on public.registration_requests (created_at desc);

create or replace function public.is_mazaheri_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.admin_users
    where user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_mazaheri_admin() from public;
grant execute on function public.is_mazaheri_admin() to anon, authenticated;

alter table public.admin_users enable row level security;
alter table public.coaches enable row level security;
alter table public.venues enable row level security;
alter table public.classes enable row level security;
alter table public.class_sessions enable row level security;
alter table public.registration_requests enable row level security;

-- Admin membership is private; only an existing admin can inspect/manage it.
create policy "Admins manage admin list"
on public.admin_users for all to authenticated
using (public.is_mazaheri_admin())
with check (public.is_mazaheri_admin());

create policy "Public read published coaches"
on public.coaches for select to anon, authenticated
using (is_published or public.is_mazaheri_admin());
create policy "Admins manage coaches"
on public.coaches for all to authenticated
using (public.is_mazaheri_admin())
with check (public.is_mazaheri_admin());

create policy "Public read published venues"
on public.venues for select to anon, authenticated
using (is_published or public.is_mazaheri_admin());
create policy "Admins manage venues"
on public.venues for all to authenticated
using (public.is_mazaheri_admin())
with check (public.is_mazaheri_admin());

create policy "Public read published classes"
on public.classes for select to anon, authenticated
using (is_published or public.is_mazaheri_admin());
create policy "Admins manage classes"
on public.classes for all to authenticated
using (public.is_mazaheri_admin())
with check (public.is_mazaheri_admin());

create policy "Public read sessions for published classes"
on public.class_sessions for select to anon, authenticated
using (
  public.is_mazaheri_admin()
  or (
    status = 'scheduled'
    and exists (
      select 1 from public.classes c
      where c.id = class_id and c.is_published
    )
  )
);
create policy "Admins manage sessions"
on public.class_sessions for all to authenticated
using (public.is_mazaheri_admin())
with check (public.is_mazaheri_admin());

-- Visitors may submit a request, but cannot read or alter requests.
create policy "Public submit registration requests"
on public.registration_requests for insert to anon, authenticated
with check (
  status = 'pending'
  and length(trim(full_name)) between 2 and 120
  and length(trim(phone)) between 7 and 30
  and (note is null or length(note) <= 2000)
);
create policy "Admins read registration requests"
on public.registration_requests for select to authenticated
using (public.is_mazaheri_admin());
create policy "Admins update registration requests"
on public.registration_requests for update to authenticated
using (public.is_mazaheri_admin())
with check (public.is_mazaheri_admin());

grant select on public.coaches, public.venues, public.classes, public.class_sessions to anon, authenticated;
grant insert on public.registration_requests to anon, authenticated;
grant select, insert, update, delete on public.coaches, public.venues, public.classes, public.class_sessions to authenticated;
grant select, update on public.registration_requests to authenticated;
grant select, insert, delete on public.admin_users to authenticated;

-- Optional public image bucket. Admin-only uploads; public read.
insert into storage.buckets (id, name, public)
values ('mazaheri-media', 'mazaheri-media', true)
on conflict (id) do nothing;

create policy "Public read MAZAHERI media"
on storage.objects for select to anon, authenticated
using (bucket_id = 'mazaheri-media');

create policy "Admins upload MAZAHERI media"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'mazaheri-media'
  and public.is_mazaheri_admin()
);

create policy "Admins update MAZAHERI media"
on storage.objects for update to authenticated
using (bucket_id = 'mazaheri-media' and public.is_mazaheri_admin())
with check (bucket_id = 'mazaheri-media' and public.is_mazaheri_admin());

create policy "Admins delete MAZAHERI media"
on storage.objects for delete to authenticated
using (bucket_id = 'mazaheri-media' and public.is_mazaheri_admin());
