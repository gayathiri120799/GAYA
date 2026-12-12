# Bank Bridge India — Supabase backend prototype

This adds backend files only. It does not overwrite or redesign index.html, its styles,
its existing calculations, or existing navigation.

## Included
- PostgreSQL schema for bank catalogue, loan products, profiles, applications,
  eligibility snapshots, repayment schedules, verification audit records and status history.
- Row Level Security (RLS): public users can read active catalogue data; personal
  application data is owner-only.
- submit-loan-application Edge Function: requires login, validates inputs, saves
  the application, and returns a bank redirect URL from the trusted catalogue.
- Phone OTP is designed for Supabase Auth. SMS provider setup is required.
- Aadhaar remains explicitly demo-only until an authorized UIDAI ecosystem provider
  and approvals are in place.

## 1. Create a Supabase project
1. Open https://supabase.com/dashboard and create a project.
2. Save the project URL and publishable key. Do not share the database password or
   service-role/secret key.
3. In SQL Editor, run the complete file:
   supabase/migrations/202612120001_bank_bridge_backend.sql

## 2. Configure phone OTP
1. Supabase Dashboard → Authentication → Providers → Phone.
2. Enable phone sign-in.
3. Configure a supported SMS provider and its credentials.
4. Configure allowed redirect URLs for your GitHub Pages site:
   https://gayathiri120799.github.io
   and your exact site URL.
5. Test with a provider-approved test number first. A real SMS provider may charge.

The current website has no account/sign-in screen. Therefore OTP authentication and
submitting a personal application cannot be connected end-to-end without adding a
sign-in step to the frontend. This backend setup deliberately does not bypass user
authentication or make applicant records public.

## 3. Install Supabase CLI and deploy the function
Install the Supabase CLI: https://supabase.com/docs/guides/cli
Then from the repository root:
```bash
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase functions deploy submit-loan-application
```

## 4. Add catalogue data
Use Supabase Table Editor to add banks and loan_products. Enter only verified HTTPS
official bank URLs. Set interest rates with their source and rate_updated_at date.
Do not label demonstration rates as live bank offers.

## 5. Frontend connection (next integration step)
The existing GitHub Pages frontend is a static HTML app with inline JavaScript and
currently demonstrates Aadhaar/OTP locally. It has no Supabase authentication session.
To connect actual applicant records, the next frontend patch must:
- Load Supabase JS v2 and initialize it with project URL + publishable key.
- Add a phone sign-in/OTP verification step using Supabase Auth.
- Replace the demo-only application submit handler with a POST to
  /functions/v1/submit-loan-application using the signed-in user's access token.
- Read redirect_url returned by the function and show a confirmation before opening it.
- Keep the current UI, colors, pages and all existing features unchanged.
- Remove the demo Aadhaar input from any real-user flow; never ask users for a real
  Aadhaar number in this prototype.

No frontend files have been changed in this backend-only commit.

## 6. Security and scope notes
- Do not place SUPABASE_SERVICE_ROLE_KEY in index.html, script files, GitHub Pages
  variables or any public repository file.
- Only use SUPABASE_PUBLISHABLE_KEY in browser code.
- Aadhaar live verification is NOT enabled. No UIDAI connection is created by this setup.
- Bank direct API integration is NOT enabled. This version redirects users to the
  verified bank URL configured in the catalogue.
- Eligibility and EMI estimates are informational, not bank approval or sanctioned
  loan offers. Confirm terms directly with the bank.
- Before collecting real applicant personal data, complete a privacy notice, consent
  and retention policy, security review, and legal/compliance review.
