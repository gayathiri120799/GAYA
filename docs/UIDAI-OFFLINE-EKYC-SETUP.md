# Bank Bridge India — UIDAI Offline e-KYC deployment

## Important legal and operational prerequisite

As of the UIDAI Aadhaar (Authentication and Offline Verification) Amendment Regulations, 2025 (effective 9 December 2025), an entity undertaking Aadhaar Paperless Offline e-KYC verification must apply for and obtain UIDAI Offline Verification Seeking Entity (OVSE) registration under regulation 13A. Do not enable this function before Bank Bridge India/the responsible legal entity has been registered by UIDAI.

Official UIDAI OVSE page: https://www.uidai.gov.in/en/ovse  
OVSE application portal: https://ovse.uidai.gov.in/  
UIDAI contact listed for OVSE registration: ovse.registration@uidai.net.in

UIDAI currently lists technical application requirements including:
- SVG logo under 10 KB
- Callback URL
- Organisation name to display in Aadhaar App
- Domain name for verification
- Class 2 or Class 3 public certificate with two-year validity

UIDAI may update its registration conditions. Follow the current application instructions and approved technical specification.

## What this implementation does

- Uses the holder-generated UIDAI Offline Paperless e-KYC ZIP and its Share Code.
- Uses a separate SMS OTP sent to the mobile number entered by the user through Supabase Phone Auth. This is NOT a UIDAI Aadhaar OTP API call.
- Opens the official UIDAI download page: https://myaadhaar.uidai.gov.in/offline-ekyc
- Extracts the XML in the protected Supabase Edge Function.
- Verifies the XMLDSig signature against the trusted UIDAI certificate configured by the operator (never trusts a certificate supplied by the upload).
- Checks the XML reference's last four Aadhaar digits against the user's Aadhaar number.
- Recomputes and checks the registered-mobile hash using UIDAI's published formula and the user's Share Code.
- Stores only a random verification reference, user ID, status and verification timestamp. It does not store the Aadhaar number, mobile number, Share Code, ZIP, XML, name, address or photo.
- Re-checks the server-side verification status before opening the selected bank's official loan page.
- Expires the verification gate after 24 hours.
- Provides a route to continue to the bank's own KYC process without Aadhaar offline verification, as required to provide an alternative means.

This is offline document verification. It is not live UIDAI CIDR authentication and must not be described as Aadhaar OTP authentication.

## Supabase setup

1. Apply the existing migration `supabase/migrations/202612120002_aadhaar_verification_gate.sql` in the Supabase SQL Editor. The `aadhaar_verifications` table must exist with the columns used by the function.
2. In Supabase Authentication, enable Phone provider and configure a supported SMS provider/template. Test delivery to an Indian +91 mobile number. This OTP is the site's separate mobile-possession check.
3. Obtain OVSE registration approval for the entity and the domain `gayathiri120799.github.io` (or the production custom domain if changed).
4. Obtain the currently accepted UIDAI Offline e-KYC XML signing certificate from UIDAI's official documentation. Convert the certificate to PEM if UIDAI supplies DER/CER. Do not use a certificate copied from an uploaded XML.
5. Configure Supabase Edge Function secrets:
   - `UIDAI_OVSE_REGISTRATION_ID`: the actual UIDAI-issued OVSE registration identifier. Do not set a placeholder.
   - `UIDAI_OFFLINE_CERT_PEM`: the current UIDAI signing certificate in PEM format.
6. Deploy the function from the repository root:
   ```sh
   supabase functions deploy verify-aadhaar-offline
   ```
7. Ensure `supabase/config.toml` keeps `verify_jwt = true` for this function.
8. Confirm the GitHub Pages deployment completes, then test with a real test account and the holder's own newly downloaded UIDAI XML. Never use another person's Aadhaar file.

## User flow

1. From the eligibility result, choose Verify Identity to Apply.
2. Open the official UIDAI Offline e-KYC portal in a new tab.
3. The holder completes UIDAI's own OTP step, chooses a Share Code and downloads the ZIP.
4. Return to Bank Bridge India, enter Aadhaar number and the same registered mobile number, upload the ZIP and enter the Share Code.
5. Request and enter the separate site mobile OTP.
6. The Edge Function checks OVSE registration configuration, ZIP password, XML format, UIDAI digital signature, reference suffix and mobile hash.
7. Only a successful server response creates the verification status. The application redirect performs a second server-side status check.
8. The bank handles its own loan application and KYC.

## Security and compliance notes

- Do not put the UIDAI certificate private key, Supabase service-role key or SMS provider secrets in the frontend or GitHub.
- Do not log or retain Aadhaar number, OTP, Share Code, ZIP or extracted XML.
- Provide a privacy notice, informed consent, grievance/contact details, and an alternative viable identity route. UIDAI rules say service should not be denied solely because a resident refuses or cannot complete Aadhaar authentication/offline verification.
- Do not use this flow as a substitute for a bank's own KYC/AML requirements.
- Do not enable the function until OVSE registration and current UIDAI technical requirements are satisfied.

## Official references

- UIDAI Offline e-KYC: https://uidai.gov.in/en/aadhaar-paperless-offline-e-kyc
- UIDAI Aadhaar online services: https://www.uidai.gov.in/en/aadhaar-online-services
- UIDAI OVSE registration: https://www.uidai.gov.in/en/ovse
- UIDAI 2025 amendment regulations: https://uidai.gov.in/images/Gazette_dated_9_dec_2025.pdf
