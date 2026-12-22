# Bank Bridge India — Flutter Android Application

Production-structured Flutter Android application built directly from the existing **Bank Bridge India** website (`../index.html`), preserving all original website files intact.

**Brand Colors**: Navy `#12366F` • Orange `#FF7900` • Green `#16833B`

---

## Features Implemented

- **Bank Discovery**: 7 regions, 36 states/UTs with deduplicated districts, 7 Public Sector banks, 6 Private banks, **all 33 existing RRB records** from `index.html`, search, bookmarks, and branch directory.
- **Loan Comparison**: All 9 loan categories (Home, Personal, Education, Agriculture, Vehicle, Business, Gold, Medical, Travel), indicative interest rate ranking, **PREFERABLE** badge on lowest rate, live EMI & total interest side-by-side, save & share comparisons.
- **Eligibility Check**: Age, monthly income, existing monthly EMIs (FOIR %), applicant type, credit history, document readiness, visual score gauge, and clear plain-English explanations.
- **EMI Calculator**: Principal, interest rate, tenure, first payment date, principal vs interest visual split bar, **complete monthly amortization schedule**, **custom payment-date simple daily interest estimator**, save & share reports.
- **Official Bank KYC & Apply Redirect**: Opens each bank's verified official HTTPS portal without passing any personal data in URLs. Never collects Aadhaar numbers or pretends to approve loans.
- **Authentication (Firebase)**: Email registration, email login, password reset, mobile OTP sign-in, session persistence, and logout.
- **User Dashboard**: Saved banks, saved loan comparisons, EMI calculation history, application portal link history, dark/light theme, and privacy-conscious settings.
- **Optional Premium (RevenueCat)**: Pro subscription screen for advanced sharing/reports while keeping core bank discovery, comparison, and EMI calculators **free**.
- **Analytics (PostHog)**: Privacy-conscious event tracking (`app_opened`, `user_registered`, `user_logged_in`, `bank_searched`, `loan_compared`, `emi_calculated`, `application_portal_clicked`) with an opt-out toggle in Settings.
- **OTA Updates (Shorebird)**: `shorebird.yaml` template included.

---

## Setup Instructions

### 1. Supabase PostgreSQL Backend
1. Open your Supabase project → **SQL Editor**.
2. Run `../supabase/migrations/202612220001_mobile_app_schema.sql` (adds `users`, `user_profiles`, `bank_branches`, `regional_rural_banks`, `loan_comparisons`, `emi_calculations`, `saved_banks`, `application_history`, `subscription_status`, and extends `banks` and `loan_products` with strict RLS).
3. Run `../supabase/seed_bank_bridge.sql` to populate all banks, all 33 RRBs, sample branches, and loan products.
4. Enable **Third-Party Auth → Firebase** in Supabase Auth settings so Firebase ID tokens (`sub` claim) authenticate RLS policies cleanly via `public.requesting_user_id()`.

### 2. Firebase Authentication
1. Create a Firebase project and add an Android app with package name `in.bankbridge.bank_bridge_india`.
2. Download `google-services.json` and place it at `android/app/google-services.json` (already gitignored — never commit!).
3. Enable **Email/Password** (and **Phone** with your SHA-1/SHA-256 fingerprints if using Mobile OTP) in Firebase Authentication.

### 3. PostHog, RevenueCat & Environment Config
1. Copy `.env.example.json` to `.env.json` (already gitignored!):
   ```bash
   cp .env.example.json .env.json
   ```
2. Fill in your **public client** keys (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `POSTHOG_API_KEY`, `REVENUECAT_ANDROID_API_KEY`). **Never** put `service_role` or private secret keys in `.env.json`.

### 4. Shorebird OTA Updates
```bash
shorebird init
shorebird release android
shorebird patch android
```

---

## Running, Testing & Building APK

```bash
cd mobile_app
flutter pub get
flutter analyze
flutter test

# Run with your local .env.json
flutter run --dart-define-from-file=.env.json

# Build release Android APK
flutter build apk --release --dart-define-from-file=.env.json
```

> **Windows Android SDK Note**: If your Android SDK path contains a space (e.g., `C:\Users\Hp 1\Music\SDK`), Gradle/NDK tools may warn or fail. Move or create a junction to a space-free path such as `C:\Android\Sdk` and set `ANDROID_HOME=C:\Android\Sdk`.

---

## Security Notes

- `.env`, `.env.json`, `google-services.json`, `key.properties`, `*.jks`, and `*.keystore` are excluded in `.gitignore`.
- No secret/service-role keys are committed to source code or GitHub.
- `android:usesCleartextTraffic="false"` enforces HTTPS-only network traffic.
- `UrlLauncherService` only launches validated `https://` URLs with zero PII appended.
- Do not ask users for bank passwords, PINs, OTPs, PAN, or Aadhaar numbers.
