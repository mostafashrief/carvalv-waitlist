-- Android waiting list for carvalv.com. NOT APPLIED YET: needs the founder's OK. Safe to run twice.
-- The website can only add an email through join_android_waitlist. Nobody can read the list from the website.
create table if not exists public.android_waitlist (
  id uuid primary key default gen_random_uuid(),
  email text not null unique check (char_length(email) <= 254 and email = lower(email) and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  language text not null default 'ar' check (language in ('en', 'ar')),
  ref text check (ref ~ '^[a-z0-9-]{1,40}$'),
  consent text not null,                       -- which consent line they saw
  created_at timestamptz not null default now()
);
alter table public.android_waitlist enable row level security;
revoke all on public.android_waitlist from public, anon, authenticated;

create or replace function public.join_android_waitlist(p_email text, p_language text, p_ref text default null)
returns void language plpgsql security definer set search_path = '' as $$
begin
  -- A flood of fake sign-ups stops here.
  if (select count(*) from public.android_waitlist where created_at > now() - interval '1 day') >= 1000 then
    raise exception 'try again tomorrow';
  end if;
  -- Already on the list: same answer, so nobody can find out who is on it.
  insert into public.android_waitlist (email, language, ref, consent)
  values (lower(trim(p_email)), case when p_language = 'en' then 'en' else 'ar' end, p_ref, '2026-12-30')
  on conflict (email) do nothing;
end $$;
revoke all on function public.join_android_waitlist(text, text, text) from public;
grant execute on function public.join_android_waitlist(text, text, text) to anon, authenticated;

-- How many: select count(*) from public.android_waitlist;
-- Undo:     drop function public.join_android_waitlist(text, text, text); drop table public.android_waitlist;
