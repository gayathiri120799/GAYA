# Bank Bridge India — Integration and deployment status

This repository contains the website, Supabase schema migrations, and the loan-application Edge Function. This guide separates code already committed from external dashboard/provider steps that cannot be completed from GitHub.

## Current implementation

| Area | In the repository | External step still required |
|---|---|---|
| Website | Existing Bank Bridge India interface and Supabase browser client | GitHub Pages must finish publishing the latest `main` commit |
| Phone OTP | Frontend now calls Supabase Auth `signInWithOtp` and `verifyOtp` | Configure an SMS provider in Supabase and test delivery |
| Phone audit | Migration `202612120003_phone_verification_audit.sql` logs successful Supabase phone confirmation | Apply the migrations in the target Supabase project |
| Database | Bank Bridge schema and phone verification audit migrations | Run the migrations in Supabase SQL Editor |
| Loan enquiry | Frontend form submits through `submit-loan-application`; function validates signed-in user, verified phone, age declaration and consent | Deploy the function and configure Supabase |
| Bank KYC | Apply Loan opens the selected bank's official application website | The applicant completes KYC and submits the actual loan application directly with that bank |

## 1. Configure phone OTP

1. In Supabase Dashboard, open Authentication → Providers → Phone.
2. Configure a supported SMS provider and save.
3. Test requesting and verifying a real OTP.
4. Confirm an authenticated user session is created.

Do not paste an SMS provider secret or Supabase service-role key into this repository or browser code.

## 2. Apply database migrations

Run every not-yet-applied migration in timestamp order, including `202612170001_mobile_auth_only.sql`. This migration restricts verification status to mobile authentication only.

Run the remaining SQL migrations in numerical order from the `supabase/migrations` folder in the target Supabase project. Do not run removed or retired migration files from older project versions.

## 3. Deploy the loan Edge Function

From the repository root:

```bash
supabase login
supabase link --project-ref xfhkgedunupxzhatjxcq
supabase functions deploy submit-loan-application
```

The function uses Supabase-provided environment values. Do not place the service-role key in frontend JavaScript or GitHub files.

## 4. Bank KYC and loan application

When the applicant selects Apply for Loan, the site opens the selected bank's official loan application website. The applicant completes all KYC, identity checks, document uploads and final application submission on that bank's website. The bank controls its own eligibility, KYC and approval process.

The site's phone OTP confirms access to the applicant's mobile account only; it is not identity verification or bank KYC. Applicants confirm they are 18+ without submitting a date of birth.

## 5. Acceptance tests

- [ ] GitHub Pages shows the latest `main` version.
- [ ] Supabase phone OTP sends and verifies successfully.
- [ ] Loan enquiry rejects unauthenticated users.
- [ ] Applicant can request and verify an SMS OTP, then save an enquiry with age confirmation and consent.
- [ ] Loan submission validates the signed-in phone, applicant details, age and consent.
- [ ] Apply Loan opens the selected bank's official application page.
- [ ] The applicant completes KYC and submits the actual application directly on the bank's website.

This is a loan-discovery and bank-redirect prototype, not a bank-operated loan approval or KYC service.

## 6. Official bank loan application redirect

The eligibility result includes an Apply action that opens the selected bank's official loan page when a verified direct link exists. Where a product-specific application URL is unavailable, the configured bank website is used as a fallback. No applicant personal data is appended to the redirect URL.

See [BANK_APPLICATION_REDIRECTS.md](BANK_APPLICATION_REDIRECTS.md) for configured official links and fallback rules.
