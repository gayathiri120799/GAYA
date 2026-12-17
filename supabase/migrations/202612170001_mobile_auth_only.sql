-- Bank Bridge India: remove legacy identity-verification states.
-- Bank Bridge India verifies mobile access only. The selected bank performs KYC.
begin;

update public.loan_applications
set verification_status = case
  when verification_status = 'verified_by_partner' then 'mobile_verified'
  else 'mobile_pending'
end
where verification_status not in ('mobile_pending','mobile_verified');

alter table public.loan_applications
  drop constraint if exists loan_applications_verification_status_check;

alter table public.loan_applications
  add constraint loan_applications_verification_status_check
  check (verification_status in ('mobile_pending','mobile_verified'));

comment on column public.loan_applications.verification_status is
  'Bank Bridge India mobile-authentication state only. Bank KYC is completed directly with the selected bank.';

commit;
