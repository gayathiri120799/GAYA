-- Bank Bridge India: server-side Aadhaar verification state.
-- Apply this migration in Supabase SQL Editor before deploying the updated
-- submit-loan-application Edge Function.
-- Never store Aadhaar numbers, Aadhaar OTPs, Aadhaar XML, biometrics or secrets.

create table if not exists public.aadhaar_verifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  provider_reference text not null,
  status text not null check (status in ('pending','verified','failed')),
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  constraint aadhaar_verified_timestamp check (
    (status = 'verified' and verified_at is not null) or
    (status <> 'verified' and verified_at is null)
  )
);

create unique index if not exists aadhaar_verifications_user_verified_idx
  on public.aadhaar_verifications(user_id) where status = 'verified';

alter table public.aadhaar_verifications enable row level security;

drop policy if exists "owner reads own aadhaar verification status" on public.aadhaar_verifications;
create policy "owner reads own aadhaar verification status"
  on public.aadhaar_verifications
  for select to authenticated
  using (user_id = (select auth.uid()));

revoke all on public.aadhaar_verifications from anon, authenticated;
grant select on public.aadhaar_verifications to authenticated;

-- Only the Supabase service role / trusted provider callback may write verification outcomes.
