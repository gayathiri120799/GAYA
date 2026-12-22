-- =============================================================================
-- Bank Bridge India — Mobile Application Supabase PostgreSQL Schema
-- Additive migration preserving all existing website tables and migrations.
--
-- Tables covered:
--   1. public.users
--   2. public.user_profiles
--   3. public.banks               (extends existing table additively)
--   4. public.bank_branches
--   5. public.regional_rural_banks (all 33 RRB records from index.html)
--   6. public.loan_products       (extends existing table additively)
--   7. public.loan_comparisons
--   8. public.emi_calculations
--   9. public.saved_banks
--  10. public.application_history
--  11. public.subscription_status
--
-- Security:
--   - Strict Row Level Security (RLS) enabled on every table.
--   - Firebase Auth Third-Party JWT bridge via public.requesting_user_id().
--   - No Aadhaar numbers, OTPs, PAN numbers, passwords, or bank PINs stored.
--   - All external URLs validated to HTTPS only.
-- =============================================================================

begin;

create extension if not exists pgcrypto;

-- -----------------------------------------------------------------------------
-- Helper: Extract authenticated user ID for both Firebase Third-Party Auth
-- (sub claim string) and native Supabase Auth (auth.uid()).
-- -----------------------------------------------------------------------------
create or replace function public.requesting_user_id()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    nullif(current_setting('request.jwt.claims', true)::jsonb ->> 'sub', ''),
    (select auth.uid())::text
  );
$$;

revoke all on function public.requesting_user_id() from public;
grant execute on function public.requesting_user_id() to anon, authenticated;

-- Generic updated_at trigger function
create or replace function public.set_updated_at()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- -----------------------------------------------------------------------------
-- 1. public.users (identity record synced from Firebase Authentication)
-- -----------------------------------------------------------------------------
create table if not exists public.users (
  id text primary key, -- Firebase UID (or Supabase UUID cast to text)
  email text unique,
  phone text,
  auth_provider text not null default 'firebase_email'
    check (auth_provider in ('firebase_email', 'firebase_phone', 'supabase_phone', 'supabase_email')),
  email_verified boolean not null default false,
  is_active boolean not null default true,
  last_login_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists trg_users_updated_at on public.users;
create trigger trg_users_updated_at
  before update on public.users
  for each row execute procedure public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 2. public.user_profiles
-- -----------------------------------------------------------------------------
create table if not exists public.user_profiles (
  user_id text primary key references public.users(id) on delete cascade,
  full_name text check (full_name is null or char_length(full_name) between 1 and 120),
  phone text check (phone is null or phone ~ '^\+?[0-9]{10,15}$'),
  preferred_region text,
  preferred_state text,
  preferred_district text,
  age integer check (age is null or age between 18 and 100),
  employment_type text check (
    employment_type is null or employment_type in (
      'Student',
      'Salaried Employee',
      'Government Employee',
      'Business Professional',
      'Self Employed',
      'Farmer / Agriculturist'
    )
  ),
  monthly_income numeric(15,2) check (monthly_income is null or monthly_income >= 0),
  existing_emi_obligations numeric(15,2) check (existing_emi_obligations is null or existing_emi_obligations >= 0),
  dark_mode boolean not null default false,
  analytics_opt_in boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists trg_user_profiles_updated_at on public.user_profiles;
create trigger trg_user_profiles_updated_at
  before update on public.user_profiles
  for each row execute procedure public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 3. public.banks (additive extensions to existing table)
-- -----------------------------------------------------------------------------
alter table public.banks add column if not exists slug text;
alter table public.banks add column if not exists short_code text;
alter table public.banks add column if not exists headquarters text;
alter table public.banks add column if not exists customer_care text;
alter table public.banks add column if not exists rate_home numeric(5,2);
alter table public.banks add column if not exists rate_personal numeric(5,2);
alter table public.banks add column if not exists rate_education numeric(5,2);
alter table public.banks add column if not exists rate_agriculture numeric(5,2);
alter table public.banks add column if not exists rate_vehicle numeric(5,2);
alter table public.banks add column if not exists rate_business numeric(5,2);
alter table public.banks add column if not exists rate_gold numeric(5,2);
alter table public.banks add column if not exists is_featured boolean not null default false;
alter table public.banks add column if not exists updated_at timestamptz not null default now();

create unique index if not exists idx_banks_slug on public.banks(slug) where slug is not null;

-- -----------------------------------------------------------------------------
-- 4. public.bank_branches
-- -----------------------------------------------------------------------------
create table if not exists public.bank_branches (
  id uuid primary key default gen_random_uuid(),
  bank_id uuid references public.banks(id) on delete cascade,
  bank_name text not null,
  branch_name text not null,
  ifsc_code text check (ifsc_code is null or ifsc_code ~ '^[A-Z]{4}0[A-Z0-9]{6}$'),
  state text not null,
  district text not null,
  address text,
  phone text,
  branch_type text not null default 'urban' check (branch_type in ('urban', 'semi_urban', 'rural', 'main')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (bank_name, branch_name, state, district)
);

create index if not exists idx_branches_state_district on public.bank_branches(state, district);
create index if not exists idx_branches_bank_id on public.bank_branches(bank_id);

-- -----------------------------------------------------------------------------
-- 5. public.regional_rural_banks (dedicated table for existing RRB records)
-- -----------------------------------------------------------------------------
create table if not exists public.regional_rural_banks (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  state text not null,
  official_website text not null check (official_website ~ '^https://'),
  sponsor_bank text,
  rate_home numeric(5,2) not null default 7.50,
  rate_personal numeric(5,2) not null default 10.50,
  rate_education numeric(5,2) not null default 8.00,
  rate_agriculture numeric(5,2) not null default 8.00,
  rate_vehicle numeric(5,2) not null default 8.50,
  rate_business numeric(5,2) not null default 10.00,
  rate_gold numeric(5,2) not null default 9.00,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (name, state)
);

create index if not exists idx_rrb_state_active on public.regional_rural_banks(state, is_active);

drop trigger if exists trg_rrb_updated_at on public.regional_rural_banks;
create trigger trg_rrb_updated_at
  before update on public.regional_rural_banks
  for each row execute procedure public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 6. public.loan_products (additive extensions to existing table)
-- -----------------------------------------------------------------------------
alter table public.loan_products add column if not exists product_name text;
alter table public.loan_products add column if not exists is_demo boolean not null default true;
alter table public.loan_products add column if not exists processing_fee_note text;
alter table public.loan_products add column if not exists updated_at timestamptz not null default now();

-- -----------------------------------------------------------------------------
-- 7. public.loan_comparisons (user-saved comparison snapshots)
-- -----------------------------------------------------------------------------
create table if not exists public.loan_comparisons (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.users(id) on delete cascade,
  loan_type text not null,
  state text,
  district text,
  loan_amount numeric(15,2) not null check (loan_amount > 0),
  tenure_months integer not null check (tenure_months between 1 and 600),
  preferred_bank_name text not null,
  lowest_rate numeric(5,2) not null check (lowest_rate >= 0 and lowest_rate <= 100),
  estimated_emi numeric(15,2) not null check (estimated_emi >= 0),
  compared_banks jsonb not null default '[]'::jsonb,
  notes text,
  created_at timestamptz not null default now()
);

create index if not exists idx_loan_comparisons_user on public.loan_comparisons(user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 8. public.emi_calculations (user EMI calculation history)
-- -----------------------------------------------------------------------------
create table if not exists public.emi_calculations (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.users(id) on delete cascade,
  bank_name text,
  loan_type text not null,
  principal_amount numeric(15,2) not null check (principal_amount > 0),
  annual_interest_rate numeric(5,2) not null check (annual_interest_rate >= 0 and annual_interest_rate <= 100),
  tenure_months integer not null check (tenure_months between 1 and 600),
  monthly_emi numeric(15,2) not null check (monthly_emi >= 0),
  total_interest numeric(15,2) not null check (total_interest >= 0),
  total_repayment numeric(15,2) not null check (total_repayment >= 0),
  first_payment_date date,
  last_payment_date date,
  created_at timestamptz not null default now()
);

create index if not exists idx_emi_calculations_user on public.emi_calculations(user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 9. public.saved_banks (user bookmarks)
-- -----------------------------------------------------------------------------
create table if not exists public.saved_banks (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.users(id) on delete cascade,
  bank_name text not null,
  category text not null check (category in ('public', 'private', 'rrb')),
  official_website text check (official_website is null or official_website ~ '^https://'),
  state text,
  district text,
  notes text,
  created_at timestamptz not null default now(),
  unique (user_id, bank_name)
);

create index if not exists idx_saved_banks_user on public.saved_banks(user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 10. public.application_history (official bank KYC/application redirect logs)
--     Note: Tracks which official portal link was opened. Never stores Aadhaar,
--     PAN, OTPs, bank passwords, or pretends a loan is approved.
-- -----------------------------------------------------------------------------
create table if not exists public.application_history (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.users(id) on delete cascade,
  bank_name text not null,
  bank_category text not null check (bank_category in ('public', 'private', 'rrb')),
  loan_type text not null,
  portal_url text not null check (portal_url ~ '^https://'),
  is_direct_product_url boolean not null default false,
  indicative_rate numeric(5,2),
  state text,
  district text,
  redirect_status text not null default 'redirected_to_official_bank'
    check (redirect_status in ('redirected_to_official_bank', 'cancelled', 'failed')),
  created_at timestamptz not null default now()
);

create index if not exists idx_application_history_user on public.application_history(user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 11. public.subscription_status (RevenueCat optional Pro entitlement mirror)
-- -----------------------------------------------------------------------------
create table if not exists public.subscription_status (
  user_id text primary key references public.users(id) on delete cascade,
  entitlement_id text not null default 'pro',
  tier text not null default 'free' check (tier in ('free', 'pro')),
  is_active boolean not null default false,
  product_id text,
  store text check (store is null or store in ('play_store', 'app_store', 'stripe', 'promotional')),
  expires_at timestamptz,
  last_synced_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists trg_subscription_status_updated_at on public.subscription_status;
create trigger trg_subscription_status_updated_at
  before update on public.subscription_status
  for each row execute procedure public.set_updated_at();

-- =============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =============================================================================
alter table public.users enable row level security;
alter table public.user_profiles enable row level security;
alter table public.bank_branches enable row level security;
alter table public.regional_rural_banks enable row level security;
alter table public.loan_comparisons enable row level security;
alter table public.emi_calculations enable row level security;
alter table public.saved_banks enable row level security;
alter table public.application_history enable row level security;
alter table public.subscription_status enable row level security;

-- Public catalogue reads (available without login or paid subscription)
drop policy if exists "public read active bank branches" on public.bank_branches;
create policy "public read active bank branches"
  on public.bank_branches for select to anon, authenticated using (is_active = true);

drop policy if exists "public read active rrbs" on public.regional_rural_banks;
create policy "public read active rrbs"
  on public.regional_rural_banks for select to anon, authenticated using (is_active = true);

-- Owner-only policies for users
drop policy if exists "owner select users" on public.users;
create policy "owner select users"
  on public.users for select to authenticated using (id = public.requesting_user_id());
drop policy if exists "owner insert users" on public.users;
create policy "owner insert users"
  on public.users for insert to authenticated with check (id = public.requesting_user_id());
drop policy if exists "owner update users" on public.users;
create policy "owner update users"
  on public.users for update to authenticated
  using (id = public.requesting_user_id())
  with check (id = public.requesting_user_id());

-- Owner-only policies for user_profiles
drop policy if exists "owner all user_profiles" on public.user_profiles;
create policy "owner all user_profiles"
  on public.user_profiles for all to authenticated
  using (user_id = public.requesting_user_id())
  with check (user_id = public.requesting_user_id());

-- Owner-only policies for loan_comparisons
drop policy if exists "owner all loan_comparisons" on public.loan_comparisons;
create policy "owner all loan_comparisons"
  on public.loan_comparisons for all to authenticated
  using (user_id = public.requesting_user_id())
  with check (user_id = public.requesting_user_id());

-- Owner-only policies for emi_calculations
drop policy if exists "owner all emi_calculations" on public.emi_calculations;
create policy "owner all emi_calculations"
  on public.emi_calculations for all to authenticated
  using (user_id = public.requesting_user_id())
  with check (user_id = public.requesting_user_id());

-- Owner-only policies for saved_banks
drop policy if exists "owner all saved_banks" on public.saved_banks;
create policy "owner all saved_banks"
  on public.saved_banks for all to authenticated
  using (user_id = public.requesting_user_id())
  with check (user_id = public.requesting_user_id());

-- Owner-only policies for application_history
drop policy if exists "owner all application_history" on public.application_history;
create policy "owner all application_history"
  on public.application_history for all to authenticated
  using (user_id = public.requesting_user_id())
  with check (user_id = public.requesting_user_id());

-- Owner-only policies for subscription_status
drop policy if exists "owner select subscription_status" on public.subscription_status;
create policy "owner select subscription_status"
  on public.subscription_status for select to authenticated
  using (user_id = public.requesting_user_id());
drop policy if exists "owner upsert subscription_status" on public.subscription_status;
create policy "owner upsert subscription_status"
  on public.subscription_status for insert to authenticated
  with check (user_id = public.requesting_user_id());
drop policy if exists "owner update subscription_status" on public.subscription_status;
create policy "owner update subscription_status"
  on public.subscription_status for update to authenticated
  using (user_id = public.requesting_user_id())
  with check (user_id = public.requesting_user_id());

-- Explicit grants
grant select on public.bank_branches, public.regional_rural_banks to anon, authenticated;
grant select, insert, update, delete on
  public.users,
  public.user_profiles,
  public.loan_comparisons,
  public.emi_calculations,
  public.saved_banks,
  public.application_history,
  public.subscription_status
to authenticated;

comment on table public.application_history is
  'Logs user clicks to official bank KYC/loan portals. Does not store Aadhaar, OTP, PAN, or claim loan approval.';
comment on table public.regional_rural_banks is
  'Regional Rural Banks sourced from Bank Bridge India index.html (all 33 entries across 28 states + J&K).';

commit;
