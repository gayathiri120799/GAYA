-- Bank Bridge India: mobile OTP login and owner-only user directory.
begin;

alter table public.profiles add column if not exists username text;

create table if not exists public.user_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('admin')),
  created_at timestamptz not null default now()
);
alter table public.user_roles enable row level security;

drop policy if exists "users read own role" on public.user_roles;
create policy "users read own role" on public.user_roles
  for select to authenticated using (user_id = (select auth.uid()));

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.user_roles where user_id = (select auth.uid()) and role = 'admin');
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to authenticated;

drop policy if exists "admin reads all profiles" on public.profiles;
create policy "admin reads all profiles" on public.profiles
  for select to authenticated using (public.is_admin());

grant select, insert, update on public.profiles to authenticated;
grant select on public.user_roles to authenticated;

comment on column public.profiles.username is 'Display username collected after successful mobile OTP verification.';
comment on table public.user_roles is 'Privileged application roles. Add the site owner as admin manually after their first verified sign-in.';
commit;
