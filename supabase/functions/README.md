# Bank Bridge India Edge Functions

## submit-loan-application
- Requires a valid signed-in Supabase user (JWT).
- Validates the application and saves it using the service role on the server.
- Returns the official loan URL from the bank catalogue, if one is configured.
- Never accepts a redirect URL supplied by the browser.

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

## Aadhaar
There is intentionally no live Aadhaar authentication function in this prototype.
The current site's Aadhaar screen is a demonstration only. Real Aadhaar authentication
requires an authorized UIDAI ecosystem partner/approval and that provider's contract/API.
Do not collect, send, or store a real Aadhaar number or OTP in this project. When an
authorized provider is contracted, implement its server-to-server adapter as a separate
function and store only the provider reference and permitted result.
