# Bank Bridge India Edge Functions

## submit-loan-application
- Requires a valid signed-in Supabase user (JWT).
- Validates the application, verified phone number, applicant details and consent.
- Saves the prototype application using the service role on the server.
- Returns the official loan URL from the selected bank catalogue, if configured.
- Never accepts a redirect URL supplied by the browser.
- The applicant completes KYC, identity checks and final loan submission directly with the bank.

Deploy:
```bash
supabase functions deploy submit-loan-application
```

The Supabase project automatically provides SUPABASE_URL, SUPABASE_ANON_KEY and
SUPABASE_SERVICE_ROLE_KEY to Edge Functions. Do not expose the service-role key.

## Mobile OTP
Use Supabase Auth Phone OTP from the browser SDK. Configure an SMS provider in
Supabase Dashboard > Authentication > Providers > Phone, then enable phone sign-in.
The user must complete OTP verification and obtain a valid session before submitting
an application. SMS delivery is not included until a provider is configured.
