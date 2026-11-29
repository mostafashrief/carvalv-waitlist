-- Waitlist referral + UTM tracking (2026-11-29)
-- Run once in the Supabase SQL editor (project fxziatkzwpzoyhuoumxk). Safe to re-run.
-- Base schema: Carvalv App/supabase/waitlist.sql

-- 1. Attribution columns on waitlist (the site cleans values before sending)
alter table waitlist
  add column if not exists ref text check (ref ~ '^[a-z0-9-]{1,40}$'),
  add column if not exists utm_source text check (char_length(utm_source) <= 40),
  add column if not exists utm_medium text check (char_length(utm_medium) <= 40),
  add column if not exists utm_campaign text check (char_length(utm_campaign) <= 60);

-- 2. One row per first visit with a ref (the site logs it once per browser per ref)
create table if not exists waitlist_visits (
  id uuid primary key default gen_random_uuid(),
  ref text not null check (ref ~ '^[a-z0-9-]{1,40}$'),
  language text check (language in ('en', 'ar')),
  created_at timestamptz default now()
);
alter table waitlist_visits enable row level security;
drop policy if exists "Anyone can log a visit" on waitlist_visits;
create policy "Anyone can log a visit" on waitlist_visits for insert with check (true);

create index if not exists waitlist_ref_idx on waitlist (ref);
create index if not exists waitlist_visits_ref_idx on waitlist_visits (ref);

-- 3. Read-only summary for the founder (SQL editor only).
--    security_invoker + revoke: the public anon key can NOT read this view through the API.
create or replace view waitlist_by_ref
with (security_invoker = true) as
select coalesce(v.ref, w.ref, '(none)') as ref,
       count(distinct v.id) as visits,
       count(distinct w.id) as signups,
       round(100.0 * count(distinct w.id) / nullif(count(distinct v.id), 0), 1) as conversion_pct
from waitlist_visits v
full outer join waitlist w on w.ref = v.ref
group by 1
order by signups desc;

revoke all on waitlist_by_ref from anon, authenticated;

-- Check: select * from waitlist_by_ref;
