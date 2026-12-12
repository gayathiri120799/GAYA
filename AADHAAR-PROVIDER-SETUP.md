# Bank Bridge India — Aadhaar OTP provider onboarding

## Current implementation status

- Mobile OTP: Supabase Phone Authentication is implemented in `index.html`. Real SMS delivery depends on enabling Phone Auth and configuring an SMS provider in the Supabase dashboard.
- Aadhaar OTP: **not active**. The repository contains a fail-closed Edge Function boundary. It does not generate, send, or verify Aadhaar OTPs and never claims successful Aadhaar verification.
- The UIDAI reference website is not opened or embedded. The production authentication flow must run through a contracted and authorised UIDAI ecosystem AUA/Sub-AUA and ASA/provider arrangement.

## Before enabling Aadhaar OTP

1. Complete the relevant UIDAI ecosystem onboarding and obtain written authorisation/contract for the intended use case.
2. Obtain the provider's official API documentation, production endpoint, client identifiers, signing/encryption requirements, callback specification and credentials.
3. Have the provider confirm that its service supports Aadhaar OTP authentication for this application and that the OTP is delivered to the mobile number registered with Aadhaar.
4. Implement the provider's exact documented protocol inside `supabase/functions/aadhaar-auth/index.ts`. Do not guess endpoint names, request formats, cryptographic steps or response codes.
5. Store credentials only as Supabase Edge Function secrets. Never put them in `index.html`, GitHub source, or browser JavaScript.
6. After the provider returns a cryptographically/authentically validated success response, write only the provider transaction reference, user ID, status and verified timestamp to `public.aadhaar_verifications`. Do not store Aadhaar numbers, OTPs, biometrics or Aadhaar XML.
7. Keep the server-side loan submission check in `submit-loan-application`. Never trust a frontend boolean such as `aadhaarVerified`.

## Supabase deployment

Apply the new migration in SQL Editor:

```sql
-- Run the complete file:
supabase/migrations/202612120002_aadhaar_verification_gate.sql
```

Deploy both functions after applying the migration:

```bash
supabase functions deploy aadhaar-auth
supabase functions deploy submit-loan-application
```

## Important

The updated application submission function now rejects applications unless a verified row exists in `aadhaar_verifications`. Since the provider is not onboarded yet, loan submissions remain blocked by design. Do not manually insert a verified row or bypass this check for testing.

A separately verified Supabase phone number does not prove that it is the same number registered with Aadhaar. Only the authorised Aadhaar authentication result can establish the Aadhaar OTP verification outcome.
