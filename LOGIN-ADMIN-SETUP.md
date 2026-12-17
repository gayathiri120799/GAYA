# Bank Bridge India — Mobile OTP Login and Owner Dashboard

## What this update adds
- A mandatory login screen before the existing website is accessible.
- Username, email address and mobile number collection.
- SMS OTP sign-in through Supabase Phone Auth.
- A private owner dashboard listing usernames, emails, mobile numbers and registration dates.
- An Excel .xlsx export generated in the owner's browser.
- Existing banking pages, calculations and navigation remain in index.html.

## Required Supabase setup (must be completed before live login works)

### 1. Apply the new migration
1. Open the Supabase project used by Bank Bridge India.
2. Go to SQL Editor → New query.
3. Open supabase/migrations/202612170002_mobile_login_admin.sql in this repository.
4. Copy the complete SQL into the editor and click Run.
5. Confirm that profiles.username and the user_roles table exist.

### 2. Enable real SMS OTP
1. In Supabase, open Authentication → Providers → Phone.
2. Enable Phone sign-in.
3. Configure a supported SMS provider and its credentials.
4. Check the provider's sender/template requirements, country permissions and SMS balance.
5. Under Authentication → URL Configuration, add the site URL:
   https://gayathiri120799.github.io/GAYA/
6. Save and test with your own phone number in international format, such as +91XXXXXXXXXX.

The website cannot deliver a real SMS until a working provider is configured. The Send OTP button calls Supabase Phone Auth; this repository cannot send SMS by itself. SMS charges and delivery depend on your provider.

### 3. Make your account the website owner
1. Open the deployed website and complete your first successful mobile OTP login using your own username, email and mobile number.
2. In Supabase, open Authentication → Users and find the account you just created.
3. Copy that account's UUID (User UID).
4. Open SQL Editor and run the following, replacing the placeholder with your own UUID:

    insert into public.user_roles (user_id, role)
    values ('PASTE-YOUR-AUTH-USER-UUID-HERE', 'admin')
    on conflict (user_id) do update set role = excluded.role;

5. Log out and sign in again. The OWNER DASHBOARD button should now appear.

Do not grant admin role to public users. Do not put a service-role key in frontend code or GitHub.

## Owner dashboard
The owner dashboard reads profile rows through Supabase Row Level Security. Only the account with the admin role can read all registered profiles. The Excel export contains username, email, mobile number and registration timestamp.

The file is generated locally in the owner's browser as Bank_Bridge_India_Registered_Users.xlsx. Keep it private because it contains personal information.

## Important notes
- GitHub Pages hosts the frontend only. Supabase provides authentication and database storage.
- This change does not make GitHub itself a user database.
- Do not collect or store users' OTP codes after verification.
- Do not share exported personal data publicly.
- Before a public production launch, publish a privacy notice, retention/deletion policy and contact details, and complete an appropriate security/compliance review.
- Bank KYC remains with the selected bank; this login is only website access verification.
