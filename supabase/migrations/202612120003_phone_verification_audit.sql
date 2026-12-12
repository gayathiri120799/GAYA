-- Bank Bridge India: persist successful Supabase phone authentication in the app database.
-- Supabase Auth remains the source of truth for OTP verification.
-- This trigger stores only the verification result; never stores OTPs or Twilio secrets.

create or replace function public.log_verified_phone_auth()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.phone_confirmed_at is not null
     and (
       tg_op = 'INSERT'
       or old.phone_confirmed_at is distinct from new.phone_confirmed_at
     ) then
    insert into public.verification_logs (
      user_id,
      method,
      provider_reference,
      status,
      verified_at
    )
    values (
      new.id,
      'mobile_otp',
      'supabase_auth_phone',
      'verified',
      new.phone_confirmed_at
    );
  end if;
  return new;
end;
$$;

drop trigger if exists bank_bridge_log_phone_verified on auth.users;
create trigger bank_bridge_log_phone_verified
after insert or update of phone_confirmed_at on auth.users
for each row
execute function public.log_verified_phone_auth();

-- The existing owner-only SELECT policy on verification_logs remains in force.
-- No browser insert/update policy is added. Only the trusted Auth trigger writes logs.
