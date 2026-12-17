# Bank Bridge India — Supabase prototype connection

The frontend in `index.html` connects to Supabase using the publishable key only. It now includes mobile OTP sign-in and a secure loan-enquiry submission form.

## What is connected in code
- Supabase JS v2 browser client.
- Real phone SMS OTP sign-in and verification through Supabase Auth.
- Mobile OTP sign-in and authenticated loan-enquiry submission through the `submit-loan-application` Edge Function.
- Applicant age is confirmed with an 18+ declaration; date of birth and identity documents are not collected by Bank Bridge India.
- The selected bank name, loan type, state and district are saved with the application.
- If the selected bank exists in the Supabase `banks` catalogue, the frontend sends its database ID and the Edge Function returns only the HTTPS loan URL stored in that trusted catalogue.
- The frontend blocks applicants under 18; the Edge Function checks age and verifies that the submitted mobile number matches the authenticated Supabase phone.
- Aadhaar number entry and fake demo OTP have been removed from the applicant verification flow. Aadhaar authentication is not enabled.

## Important: code is committed, but the Supabase project still needs setup
A GitHub commit does not run SQL in your Supabase database or deploy an Edge Function. Complete the steps below before treating the application as live.

## 1. Apply the database migration
1. Open the Supabase project dashboard.
2. Open **SQL Editor** → **New query**.
3. Copy the complete contents of `supabase/migrations/202612120001_bank_bridge_backend.sql` from this repository.
4. Paste it into SQL Editor and click **Run**.
5. Check **Table Editor** for the tables: `profiles`, `banks`, `loan_products`, `loan_applications`, `verification_logs`, and the supporting tables.

## 2. Enable phone OTP
1. Supabase Dashboard → **Authentication** → **Providers** → **Phone**.
2. Enable phone sign-in.
3. Configure a supported SMS provider and its credentials. Without this, the website cannot send real OTPs.
4. Add the site URL to Authentication URL Configuration / allowed redirect URLs:
   `https://gayathiri120799.github.io/GAYA/`
5. Add `https://gayathiri120799.github.io/GAYA/**` to the allowed redirect URLs.
6. Test with an approved test number first. SMS delivery may incur provider charges.

## 3. Deploy the Edge Function
Install the Supabase CLI, then run from the repository root:

```bash
supabase login
supabase link --project-ref xfhkgedunupxzhatjxcq
supabase functions deploy submit-loan-application
```

The function uses Supabase-managed server environment variables. Never put the service-role key in `index.html`, any browser file, or GitHub.

## 4. Add trusted bank catalogue records
The existing website's comparison list is still labelled as demonstration rates. To enable a verified bank redirect:
1. Add the matching bank name to Supabase `banks`.
2. Set its category to `public`, `private`, or `rrb`.
3. Add only verified HTTPS values for `official_website`, `net_banking_url`, and `loan_application_url`.
4. Set `active = true`.

Until the matching bank row and official loan URL exist, an application can be saved with its selected bank name but no bank redirect is returned.

## 5. Current limitations
- Aadhaar / UIDAI verification is not enabled. Do not ask users to enter Aadhaar numbers or OTPs. Live Aadhaar authentication requires an authorized UIDAI ecosystem provider and the required approvals.
- Direct bank API / loan origination integration is not enabled. The prototype can redirect to verified official bank URLs only.
- The frontend's existing bank/rate comparison content is demonstration data; it is not live bank pricing.
- The enquiry form requires Supabase Phone Auth, a working SMS provider, the SQL migrations and the deployed Edge Function.
- The prototype stores personal application information. Before real public use, complete a privacy notice, consent, data retention policy, security review and legal/compliance review.
- Applicants must be at least 18. This is not a credit decision or loan approval.

## Repository
https://github.com/gayathiri120799/GAYA
