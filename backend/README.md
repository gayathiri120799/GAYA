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
- `POST /api/v1/applications` — create an enquiry with consent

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
  "consent_given": true
}
```

## Important limitations and launch checklist
This is a well-structured development backend, **not a certified banking or lending platform**. It is not deployed and has not been security-audited. Before real public use:
- Add administrator authentication/authorization for bank and rate management.
- Add user authentication, abuse protection/rate limiting, HTTPS, secrets management and encrypted backups.
- Review privacy notice, consent wording, data retention/deletion, access logging and applicable Indian privacy requirements.
- Add Alembic migration scripts and CI tests before schema changes in production.
- Verify every interest rate directly with the lender; set `is_demo=false` only when supported by a current official source.
- Connect the website and Flutter app to the deployed API; GitHub Pages alone cannot host this Python API or PostgreSQL database.
- Loan enquiry submission here is not a bank submission, sanction, eligibility guarantee or approval.

Never collect/store Aadhaar numbers, OTPs, net-banking passwords, card PINs or banking credentials in this application. This initial schema intentionally does not store date of birth or full residential address.


## Aadhaar integration status (fail-closed)

The website includes an Aadhaar verification entry point, but it remains unavailable until Bank Bridge India has completed the required UIDAI/authorised-provider onboarding and a provider-specific integration has been implemented and security-reviewed.

- `GET /api/v1/identity/aadhaar/status` reports `available: false` and `status: not_configured`.
- `POST /api/v1/identity/aadhaar/verify` returns HTTP 503 until an authorised provider adapter is implemented.
- These endpoints do not accept or store Aadhaar numbers, OTPs or biometrics.
- The frontend does not send Aadhaar data to this backend. The customer can continue to the selected bank, where the bank handles its own KYC.

Do not enable Aadhaar entry or OTP handling merely by setting an environment variable. Implement and review the specific authorised provider protocol first.

## Official bank loan redirects

The website confirms the selected bank and loan type before navigating to the bank's HTTPS website. Category-specific destinations are configured only where an official product page is known. Otherwise, it uses a verified official loans landing page. If no verified loans page is configured (currently the RRB directory entries), the redirect is blocked rather than sending the customer to an unverified destination.

Bank Bridge India does not submit loan applications to banks, receive bank application credentials, or represent a redirect as a submitted application. Bank destination URLs must be periodically rechecked against the bank's official website before production use.
