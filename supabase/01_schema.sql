-- =====================================================================
-- MeowCare v1 – database schema (Supabase / PostgreSQL)
-- How to run: Supabase Dashboard → SQL Editor → New query → paste all → Run
-- Run it ONCE on a fresh project.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Enums (fixed lists of allowed values)
-- ---------------------------------------------------------------------
create type public.user_role as enum ('owner', 'sitter', 'admin');
create type public.booking_status as enum ('pending', 'accepted', 'declined', 'cancelled', 'completed');


-- ---------------------------------------------------------------------
-- 2. Tables
-- ---------------------------------------------------------------------

-- One row per user. Linked to Supabase Auth (auth.users).
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  full_name   text not null default '',
  role        public.user_role,            -- null until the user picks a role
  photo_url   text,
  created_at  timestamptz not null default now()
);

-- Phone numbers kept separately so they are NOT visible to everyone.
-- Only shown to the other person once a booking is accepted.
create table public.private_contacts (
  user_id  uuid primary key references public.profiles (id) on delete cascade,
  phone    text
);

create table public.cats (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid not null references public.profiles (id) on delete cascade,
  name          text not null,
  photo_url     text,
  birth_date    date,
  breed         text,
  diet          text,
  habits        text,
  health_notes  text,
  vet_name      text,
  vet_phone     text,
  created_at    timestamptz not null default now()
);

create table public.sitter_profiles (
  user_id           uuid primary key references public.profiles (id) on delete cascade,
  bio               text,
  experience_years  int check (experience_years >= 0),
  area              text,
  services          text[] not null default '{}',
  price_per_visit   numeric(8,2) check (price_per_visit >= 0),
  available_days    text[] not null default '{}',   -- e.g. {'mon','tue','fri'}
  is_approved       boolean not null default false,  -- only admin can set true
  created_at        timestamptz not null default now()
);

create table public.bookings (
  id              uuid primary key default gen_random_uuid(),
  owner_id        uuid not null references public.profiles (id) on delete cascade,
  sitter_id       uuid not null references public.profiles (id) on delete cascade,
  start_date      date not null,
  end_date        date not null,
  visits_per_day  int not null default 1 check (visits_per_day between 1 and 3),
  notes           text,
  status          public.booking_status not null default 'pending',
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  check (end_date >= start_date),
  check (owner_id <> sitter_id)
);

-- Join table: one booking can cover many cats.
create table public.booking_cats (
  booking_id  uuid not null references public.bookings (id) on delete cascade,
  cat_id      uuid not null references public.cats (id) on delete cascade,
  primary key (booking_id, cat_id)
);

-- Indexes for common lookups
create index cats_owner_id_idx        on public.cats (owner_id);
create index bookings_owner_id_idx    on public.bookings (owner_id);
create index bookings_sitter_id_idx   on public.bookings (sitter_id);
create index booking_cats_cat_id_idx  on public.booking_cats (cat_id);


-- ---------------------------------------------------------------------
-- 3. Helper function
-- ---------------------------------------------------------------------
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$$;

-- True if the logged-in user is the sitter on a booking that includes this cat.
-- (security definer avoids a policy loop between cats and booking_cats)
create or replace function public.is_sitter_for_cat(p_cat_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.booking_cats bc
    join public.bookings b on b.id = bc.booking_id
    where bc.cat_id = p_cat_id
      and b.sitter_id = (select auth.uid())
  );
$$;


-- ---------------------------------------------------------------------
-- 4. Triggers
-- ---------------------------------------------------------------------

-- 4a. Create a profile + contact row automatically when someone signs up.
--     (Pass full_name in sign-up metadata from Flutter.)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''));

  insert into public.private_contacts (user_id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();


-- 4b. Users can pick owner/sitter ONCE, and can never make themselves admin.
--     (Runs as the app user; changes made in the SQL Editor are allowed.)
create or replace function public.protect_profile_role()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.role is distinct from old.role
     and current_user = 'authenticated'
     and not public.is_admin() then
    if old.role is not null or new.role = 'admin' then
      raise exception 'You cannot change this role';
    end if;
  end if;
  return new;
end;
$$;

create trigger protect_profile_role
  before update on public.profiles
  for each row execute procedure public.protect_profile_role();


-- 4c. Sitters cannot approve themselves.
create or replace function public.protect_sitter_approval()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user = 'authenticated' and not public.is_admin() then
    if tg_op = 'INSERT' then
      new.is_approved := false;
    else
      new.is_approved := old.is_approved;
    end if;
  end if;
  return new;
end;
$$;

create trigger protect_sitter_approval
  before insert or update on public.sitter_profiles
  for each row execute procedure public.protect_sitter_approval();


-- 4d. Booking status rules:
--     sitter: pending → accepted / declined
--     owner : pending/accepted → cancelled, accepted → completed
create or replace function public.check_booking_update()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if current_user <> 'authenticated' or public.is_admin() then
    new.updated_at := now();
    return new;
  end if;

  if new.owner_id <> old.owner_id or new.sitter_id <> old.sitter_id then
    raise exception 'Cannot change who is in the booking';
  end if;

  if new.status <> old.status then
    if uid = old.sitter_id and old.status = 'pending'
       and new.status in ('accepted', 'declined') then
      null;
    elsif uid = old.owner_id and old.status in ('pending', 'accepted')
       and new.status = 'cancelled' then
      null;
    elsif uid = old.owner_id and old.status = 'accepted'
       and new.status = 'completed' then
      null;
    else
      raise exception 'Status change from % to % is not allowed', old.status, new.status;
    end if;
  end if;

  new.updated_at := now();
  return new;
end;
$$;

create trigger check_booking_update
  before update on public.bookings
  for each row execute procedure public.check_booking_update();


-- ---------------------------------------------------------------------
-- 5. Row Level Security (who can see / change what)
-- ---------------------------------------------------------------------
alter table public.profiles          enable row level security;
alter table public.private_contacts  enable row level security;
alter table public.cats              enable row level security;
alter table public.sitter_profiles   enable row level security;
alter table public.bookings          enable row level security;
alter table public.booking_cats      enable row level security;

-- profiles: any logged-in user can see names/photos; edit only your own
create policy "profiles: logged-in users can read"
  on public.profiles for select to authenticated
  using (true);

create policy "profiles: update own"
  on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- private_contacts: own number, or the other person in an accepted/completed booking
create policy "contacts: read own or booking partner"
  on public.private_contacts for select to authenticated
  using (
    user_id = (select auth.uid())
    or public.is_admin()
    or exists (
      select 1 from public.bookings b
      where b.status in ('accepted', 'completed')
        and (
          (b.owner_id  = (select auth.uid()) and b.sitter_id = private_contacts.user_id)
          or
          (b.sitter_id = (select auth.uid()) and b.owner_id  = private_contacts.user_id)
        )
    )
  );

create policy "contacts: update own"
  on public.private_contacts for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- cats: owners manage their own cats
create policy "cats: owner full access"
  on public.cats for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

-- cats: a sitter can read cats that are in their bookings
create policy "cats: sitter reads booked cats"
  on public.cats for select to authenticated
  using (public.is_sitter_for_cat(id));

create policy "cats: admin reads all"
  on public.cats for select to authenticated
  using (public.is_admin());

-- sitter_profiles: approved sitters are public to logged-in users
create policy "sitters: read approved, own, or admin"
  on public.sitter_profiles for select to authenticated
  using (is_approved or user_id = (select auth.uid()) or public.is_admin());

create policy "sitters: create own (sitter role only)"
  on public.sitter_profiles for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.role = 'sitter'
    )
  );

create policy "sitters: update own or admin"
  on public.sitter_profiles for update to authenticated
  using (user_id = (select auth.uid()) or public.is_admin())
  with check (user_id = (select auth.uid()) or public.is_admin());

-- bookings: only the owner, the sitter, or admin can see a booking
create policy "bookings: read own"
  on public.bookings for select to authenticated
  using (
    owner_id = (select auth.uid())
    or sitter_id = (select auth.uid())
    or public.is_admin()
  );

-- bookings: owners create pending requests to approved sitters only
create policy "bookings: owner creates request"
  on public.bookings for insert to authenticated
  with check (
    owner_id = (select auth.uid())
    and status = 'pending'
    and exists (
      select 1 from public.sitter_profiles sp
      where sp.user_id = bookings.sitter_id and sp.is_approved
    )
  );

-- bookings: owner or sitter can update (status rules enforced by trigger 4d)
create policy "bookings: owner or sitter updates"
  on public.bookings for update to authenticated
  using (owner_id = (select auth.uid()) or sitter_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()) or sitter_id = (select auth.uid()));

-- booking_cats: visible if you can see the booking
create policy "booking_cats: read if booking visible"
  on public.booking_cats for select to authenticated
  using (
    exists (select 1 from public.bookings b where b.id = booking_cats.booking_id)
  );

-- booking_cats: owner adds their own cats to their own pending booking
create policy "booking_cats: owner adds own cats"
  on public.booking_cats for insert to authenticated
  with check (
    exists (
      select 1 from public.bookings b
      where b.id = booking_cats.booking_id
        and b.owner_id = (select auth.uid())
        and b.status = 'pending'
    )
    and exists (
      select 1 from public.cats c
      where c.id = booking_cats.cat_id
        and c.owner_id = (select auth.uid())
    )
  );


-- ---------------------------------------------------------------------
-- 6. AFTER you sign up in the app: make yourself admin (run separately)
-- ---------------------------------------------------------------------
-- update public.profiles
-- set role = 'admin'
-- where id = (select id from auth.users where email = 'YOUR_EMAIL_HERE');
