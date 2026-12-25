-- =====================================================================
-- MeowCare – Booking additions
-- How to run: Supabase Dashboard → SQL Editor → New query → paste → Run
-- Run it ONCE (after meowcare_schema_v1.sql).
-- =====================================================================

-- 1. Remember the price at the moment of booking, so a later price change
--    by the sitter doesn't change old bookings.
alter table public.bookings
  add column price_per_visit numeric(8,2);

-- The database fills the price in itself from the sitter's profile,
-- so the app can't send a fake price.
create or replace function public.set_booking_price()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  select sp.price_per_visit into new.price_per_visit
  from public.sitter_profiles sp
  where sp.user_id = new.sitter_id;
  return new;
end;
$$;

create trigger set_booking_price
  before insert on public.bookings
  for each row execute procedure public.set_booking_price();


-- 2. Create a booking AND its cats in one step.
--    If anything fails, nothing is saved (no half-made bookings).
--    Runs as the logged-in user, so all the normal security rules apply.
create or replace function public.create_booking(
  p_sitter_id uuid,
  p_start_date date,
  p_end_date date,
  p_visits_per_day int,
  p_notes text,
  p_cat_ids uuid[]
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  new_id uuid;
begin
  if p_cat_ids is null or array_length(p_cat_ids, 1) is null then
    raise exception 'Please choose at least one cat';
  end if;

  if p_start_date < current_date then
    raise exception 'The start date cannot be in the past';
  end if;

  insert into public.bookings
    (owner_id, sitter_id, start_date, end_date, visits_per_day, notes)
  values
    ((select auth.uid()), p_sitter_id, p_start_date, p_end_date,
     p_visits_per_day, nullif(trim(p_notes), ''))
  returning id into new_id;

  insert into public.booking_cats (booking_id, cat_id)
  select new_id, unnest(p_cat_ids);

  return new_id;
end;
$$;
