# Bank Bridge India — Integration and deployment status

This repository contains the website, Supabase schema migrations, and the loan-application Edge Function. This guide separates code already committed from external dashboard/provider steps that cannot be completed from GitHub.

## Current implementation

| Area | In the repository | External step still required |
|---|---|---|
| Website | Existing Bank Bridge India interface and Supabase browser client | GitHub Pages must finish publishing the latest `main` commit |
| Phone OTP | Supabase Auth `signInWithOtp` and `verifyOtp` flow; clear handling for Twilio error 572006 | Configure a Twilio Verify Service in Supabase and verify recipient number on a Twilio trial account |
| Phone audit | Migration `202612120003_phone_verification_audit.sql` logs successful Supabase phone confirmation | Apply all migrations in order |
| Database | Migrations `202612120001`, `202612120002`, and `202612120003` | Run them in the target Supabase project |
| Loan submission | `submit-loan-application` Edge Function validates signed-in user, verified phone, applicant inputs, consent, and server-side Aadhaar status | Deploy the function and set Supabase function secrets |
| Aadhaar | Explicit pending-authorised-integration status; no Aadhaar number/OTP is collected; server-side fail-closed gate | Contract/onboard an authorised UIDAI AUA/Sub-AUA ecosystem provider and implement its approved API/callback |

## 1. Configure Twilio Verify for phone OTP

The Twilio Account SID starts with `AC`. It is **not** the Verify Service SID.

1. In Twilio Console, open **Verify → Services**.
2. Create or open the Bank Bridge India Verify Service.
3. Copy the **Verify Service SID**, which starts with `VA`.
4. In Supabase Dashboard, open **Authentication → Providers → Phone**.
5. Select **Twilio Verify** as the SMS provider.
6. Enter the Verify Service SID in the Verify Service ID field and save.
7. On a Twilio trial account, verify the destination phone number in Twilio before testing.
8. Test requesting and verifying a real OTP from the deployed website.

Do not paste a Twilio Auth Token, Supabase service-role key, or other secret into this repository or the browser.

## 2. Apply database migrations

Open the Supabase SQL Editor for the project and run these files in numerical order:

1. `supabase/migrations/202612120001_bank_bridge_backend.sql`
2. `supabase/migrations/202612120002_aadhaar_verification_gate.sql`
3. `supabase/migrations/202612120003_phone_verification_audit.sql`

The third migration depends on the `verification_logs` table created by the first migration. Confirm each script completes without an SQL error before moving to the next.

## 3. Deploy the loan Edge Function

Install and sign in to the Supabase CLI, then run from the repository root:

```bash
supabase login
supabase link --project-ref xfhkgedunupxzhatjxcq
supabase functions deploy submit-loan-application
```

The function uses Supabase-provided `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY` environment values. Do not place the service-role key in frontend JavaScript or GitHub files. Check the function logs after deployment.

## 4. Aadhaar verification — required legal/provider dependency

The website currently displays:

> Aadhaar verification status: Pending authorised integration.  
> No Aadhaar number is requested, no Aadhaar OTP is generated, and no Aadhaar verification is claimed.

This is intentional. Real Aadhaar authentication is not a generic SMS OTP feature. It requires onboarding and approved integration with an authorised UIDAI AUA/Sub-AUA ecosystem provider. The provider must supply its approved API specification, authentication/callback method, client credentials, and production onboarding approval.

Once that provider is available, implement its server-to-server flow in a Supabase Edge Function. Only that trusted backend/provider callback may write a successful result to `public.aadhaar_verifications`. Store only the minimum provider reference and verification outcome required; do not store Aadhaar OTPs, biometrics, Aadhaar XML, or unnecessary Aadhaar identifiers.

**Do not** set `aadhaarVerified = true` in browser code, insert a fake verified row, or remove the server-side gate. Phone OTP verification does not prove Aadhaar identity.

## 5. Acceptance tests before calling the project live

- [ ] GitHub Pages shows the latest `main` version.
- [ ] All three SQL migrations execute successfully in the intended Supabase project.
- [ ] Supabase Phone provider is configured for Twilio Verify with the correct `VA...` service SID.
- [ ] A trial recipient phone number is verified in Twilio.
- [ ] SMS OTP is received and a valid OTP signs the user in.
- [ ] A wrong/expired OTP is rejected.
- [ ] A verified phone event appears in the signed-in user's verification log.
- [ ] Edge Function is deployed and rejects unauthenticated requests.
- [ ] Edge Function rejects applications with no server-verified Aadhaar record.
- [ ] Aadhaar stays visibly pending until the authorised provider integration is genuinely live.
- [ ] No Twilio Auth Token or Supabase service-role key is present in GitHub or browser code.

Until the external steps and live tests above are complete, describe this as an integrated prototype/backend implementation, not a fully production-ready banking or Aadhaar verification service.

## 6. Official bank loan application redirect

The eligibility result now includes **Apply Now — Open Official Bank Application**. It opens the previously selected bank's official loan page when a verified direct link exists. If the user did not select a bank, the current lowest indicative-rate bank is used. Where no product-specific application URL has been verified, the bank's official website is opened as a fallback. The applicant completes KYC and submits the real application on the bank's website, not on Bank Bridge India. No applicant personal data is appended to the redirect URL.

See [BANK_APPLICATION_REDIRECTS.md](BANK_APPLICATION_REDIRECTS.md) for the configured official links and fallback rules.
