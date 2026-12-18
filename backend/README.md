# Bank Bridge India — API and PostgreSQL database

FastAPI backend shared by the existing website and planned Flutter app.

## Stack
- Python 3.11+
- FastAPI + Pydantic v2
- SQLAlchemy 2
- PostgreSQL 16 (recommended); SQLite fallback for local development
- Alembic for schema migrations

## Database design
- `banks`: verified bank directory metadata and official links
- `loan_products`: Home, Personal, Education, Agriculture, Vehicle, Business and Gold
- `bank_loan_offers`: bank/product interest-rate offers, source URL, verification date, validity date, demo flag and eligibility ranges
- `loan_applications`: minimal enquiry details and generated reference
- `application_status_history`: application status audit trail
- `bank_integrations`: per-bank onboarding status (`not_connected`, `onboarding`, `sandbox`, `production`, `suspended`); stores documentation links/status only, never API secrets
- `application_bank_routes`: one record per selected lender for each enquiry, including truthful routing status and any bank acknowledgement reference
- `identity_providers`: authorised identity-verification pathway registry (bank-managed e-KYC, UIDAI-authorised AUA/KUA partner, Aadhaar offline verification)
- `identity_verification_sessions`: verification transaction metadata only; never Aadhaar numbers, OTPs, PID blocks or biometrics
- `applicant_consents`: purpose-specific consent evidence, including separate consent for sharing an enquiry with each selected bank

No bank, interest-rate or customer records are fabricated by the seed script. It only creates the seven loan product categories. Add bank data and rates only after checking the bank's official website and record the source and verification date.

## Run on Windows (VS Code terminal / PowerShell)
1. Install Python 3.11+ and PostgreSQL 16 (or Docker Desktop).
2. Open the repository folder, then:
   ```powershell
   cd backend
   py -3.11 -m venv .venv
   .venv\Scripts\Activate.ps1
   python -m pip install --upgrade pip
   pip install -r requirements.txt
   Copy-Item .env.example .env
   ```
3. Edit `.env` and set your local PostgreSQL password in `DATABASE_URL`. Never commit `.env`.
4. Create database `bank_bridge_india` in pgAdmin, then run:
   ```powershell
   python -m app.seed
   uvicorn app.main:app --reload
   ```
5. Open `http://127.0.0.1:8000/docs`. Health: `http://127.0.0.1:8000/api/v1/health`.

For Docker, set `POSTGRES_PASSWORD` in your shell and run `docker compose up --build` from this folder.

## API
- `GET /api/v1/health` — database connectivity
- `GET /api/v1/meta` — currency and safety notices
- `GET /api/v1/banks?category=public&page=1&page_size=20&search=...`
- `GET /api/v1/loan-products`
- `GET /api/v1/rates?loan_product_id=1&include_demo=false`
- `GET /api/v1/bank-integrations` — bank directory plus current partnership/API readiness
- `GET /api/v1/identity/providers` — configured Aadhaar/e-KYC pathways and their authorisation status
- `POST /api/v1/applications` — create an enquiry with consent; optional `target_bank_ids` creates a separate route record for each selected bank
- `GET /api/v1/applications/{reference_code}?email=...` — private enquiry tracking and lender-route status

Example application JSON:
```json
{
  "applicant_name": "Example Applicant",
  "mobile_number": "+919876543210",
  "email": "example@example.com",
  "occupation": "Student",
  "loan_product_id": 1,
  "requested_amount": 250000,
  "tenure_months": 60,
  "purpose": "Education expenses",
  "district": "Erode",
  "state": "Tamil Nadu",
  "consent_given": true,
  "target_bank_ids": [],
  "share_with_selected_banks_consent": false
}
```

## All-bank integration approach

The platform is designed for a bank-by-bank connector model. Each bank can move through:
1. `not_connected` — no partner access; applications must not be represented as submitted.
2. `onboarding` — partnership discussion and due diligence in progress.
3. `sandbox` — bank has granted test access; test transactions only.
4. `production` — production access has been approved and the connector has passed bank-specific testing.
5. `suspended` — connector disabled.

The current API provides the registry and records selected lender routes as `not_connected`. It does not yet call any bank's Loan Origination System (LOS), and it must not change a route to `submitted` without a real bank API response and acknowledgement. A separate adapter, secure credential configuration, signed agreement, bank testing and production approval are required for each lender. Do not put API keys, client secrets, certificates or passwords in GitHub or database text fields; use the deployment platform's secret manager.

## Aadhaar / identity verification design

The platform supports two intended routes as requested:
- **Bank-managed e-KYC:** the selected bank conducts its own approved identity-verification journey and returns a permitted status/reference.
- **Bank Bridge India via an authorised UIDAI ecosystem partner:** only after the appropriate AUA/KUA/Sub-AUA/Sub-KUA/OVSE eligibility, agreement and approvals are confirmed. This platform does not assume that it is itself authorised to query UIDAI.
- **Offline Aadhaar verification:** a separate offline verification pathway where legally permitted and supported by an authorised provider.

The seed data lists these three pathways as `not_configured`. It does not perform Aadhaar authentication. An actual provider-specific adapter, consent UX, callback verification, transaction-signature validation, expiry/replay protection and security assessment must be implemented after a provider contract and technical specifications are obtained.

The database deliberately stores only provider/session metadata and purpose-specific consent records. It must never store Aadhaar numbers, OTPs, authentication PID blocks, biometrics, or UIDAI authentication secrets. Do not build a custom Aadhaar OTP screen or send authentication requests directly to UIDAI without the required authorisation and certified infrastructure.

When an applicant selects banks, the API requires separate `share_with_selected_banks_consent=true` and records a separate bank-sharing consent for each selected lender. The current `application_processing` consent is not a substitute for the identity-verification consent that must be captured at the time the actual KYC flow starts.

The bank directory is intentionally not prefilled with guessed names or links. Add each lender only after its legal name, category and official URL are checked against an authoritative source. Interest rates must have a current official source and verification date. A missing bank record means the directory data still needs to be populated; it does not mean the bank is technically unsupported.

The new tables are created by `python -m app.seed` because the seed command runs SQLAlchemy metadata creation before adding the loan catalogue. For an existing production database, take a backup before running schema changes.

## Important limitations and launch checklist
This is a well-structured development backend, **not a certified banking or lending platform**. It is not deployed and has not been security-audited. Before real public use:
- Add administrator authentication/authorization for bank, connector and rate management before exposing management operations.
- Add user authentication, abuse protection/rate limiting, HTTPS, secrets management and encrypted backups.
- Review privacy notice, consent wording, data retention/deletion, access logging and applicable Indian privacy requirements. Review the RBI Digital Lending Directions 2025 and Aadhaar Authentication and Offline Verification Regulations with qualified compliance counsel.
- Add Alembic migration scripts and CI tests before schema changes in production.
- Verify every interest rate directly with the lender; set `is_demo=false` only when supported by a current official source.
- Connect the website and Flutter app to the deployed API; GitHub Pages alone cannot host this Python API or PostgreSQL database.
- Loan enquiry submission here is not a bank submission, sanction, eligibility guarantee or approval. The current bank connector registry is a foundation, not a live connection to every Indian bank.

Never collect/store Aadhaar numbers, OTPs, net-banking passwords, card PINs or banking credentials in this application. This initial schema intentionally does not store date of birth or full residential address.
