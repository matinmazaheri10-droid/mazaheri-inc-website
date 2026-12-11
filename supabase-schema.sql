-- MAZAHERI INC. Supabase starter schema.
-- Run only after creating your Supabase project.
create extension if not exists pgcrypto;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.admin_users where user_id=(select auth.uid())); $$;

create table if not exists public.coaches (
 id uuid primary key default gen_random_uuid(), full_name text not null, slug text unique,
 bio text, specialties text[] not null default '{}', qualifications text[] not null default '{}',
 experience_years integer check(experience_years is null or experience_years>=0),
 photo_url text, is_published boolean not null default false, sort_order integer not null default 0,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.venues (
 id uuid primary key default gen_random_uuid(), name text not null, city text, address text,
 map_url text, description text, is_published boolean not null default false,
 sort_order integer not null default 0, created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.classes (
 id uuid primary key default gen_random_uuid(), name text not null, slug text unique,
 description text, level text, coach_id uuid references public.coaches(id) on delete set null,
 venue_id uuid references public.venues(id) on delete set null,
 price numeric(12,2) check(price is null or price>=0), currency text not null default 'IRR',
 is_published boolean not null default false, sort_order integer not null default 0,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.class_sessions (
 id uuid primary key default gen_random_uuid(), class_id uuid not null references public.classes(id) on delete cascade,
 starts_at timestamptz not null, duration_minutes integer check(duration_minutes is null or duration_minutes>0),
 capacity integer check(capacity is null or capacity>=0),
 status text not null default 'scheduled' check(status in ('scheduled','cancelled','completed')),
 created_at timestamptz not null default now()
);
create table if not exists public.registration_requests (
 id uuid primary key default gen_random_uuid(),
 full_name text not null check(char_length(trim(full_name)) between 2 and 120),
 phone text not null check(char_length(trim(phone)) between 8 and 24),
 class_id uuid references public.classes(id) on delete set null,
 requested_class text, session_id uuid references public.class_sessions(id) on delete set null,
 notes text, consent boolean not null default false check(consent=true),
 status text not null default 'new' check(status in ('new','contacted','confirmed','declined','cancelled')),
 created_at timestamptz not null default now()
);

create index if not exists classes_coach_id_idx on public.classes(coach_id);
create index if not exists classes_venue_id_idx on public.classes(venue_id);
create index if not exists sessions_class_starts_idx on public.class_sessions(class_id,starts_at);
create index if not exists requests_created_at_idx on public.registration_requests(created_at desc);
create index if not exists requests_status_idx on public.registration_requests(status);

alter table public.admin_users enable row level security;
alter table public.coaches enable row level security;
alter table public.venues enable row level security;
alter table public.classes enable row level security;
alter table public.class_sessions enable row level security;
alter table public.registration_requests enable row level security;

create policy "Public or admin reads coaches" on public.coaches for select to anon,authenticated
using(is_published=true or public.is_admin());
create policy "Admins manage coaches" on public.coaches for all to authenticated
using(public.is_admin()) with check(public.is_admin());
create policy "Public or admin reads venues" on public.venues for select to anon,authenticated
using(is_published=true or public.is_admin());
create policy "Admins manage venues" on public.venues for all to authenticated
using(public.is_admin()) with check(public.is_admin());
create policy "Public or admin reads classes" on public.classes for select to anon,authenticated
using(is_published=true or public.is_admin());
create policy "Admins manage classes" on public.classes for all to authenticated
using(public.is_admin()) with check(public.is_admin());
create policy "Public or admin reads sessions" on public.class_sessions for select to anon,authenticated
using(public.is_admin() or exists(select 1 from public.classes c where c.id=class_id and c.is_published=true));
create policy "Admins manage sessions" on public.class_sessions for all to authenticated
using(public.is_admin()) with check(public.is_admin());
create policy "Visitors submit registration requests" on public.registration_requests for insert to anon,authenticated
with check(
 consent=true and status='new'
 and (class_id is null or exists(select 1 from public.classes c where c.id=class_id and c.is_published=true))
 and (session_id is null or exists(
   select 1 from public.class_sessions s join public.classes c on c.id=s.class_id
   where s.id=session_id and c.is_published=true and s.status='scheduled'
 ))
);
create policy "Admins read registration requests" on public.registration_requests for select to authenticated
using(public.is_admin());
create policy "Admins update registration requests" on public.registration_requests for update to authenticated
using(public.is_admin()) with check(public.is_admin());

grant select on public.coaches,public.venues,public.classes,public.class_sessions to anon,authenticated;
grant insert on public.registration_requests to anon,authenticated;
grant select,update on public.registration_requests to authenticated;
grant all on public.coaches,public.venues,public.classes,public.class_sessions to authenticated;

-- Create your Auth user first, then replace the placeholder and run:
-- insert into public.admin_users(user_id) values ('YOUR-AUTH-USER-UUID');
-- Never expose database passwords, service-role keys or secret keys in browser code.
