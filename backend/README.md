# Bank Bridge India — Backend API

This is the first backend foundation for the existing Bank Bridge India website and the planned Flutter Android app.

## Stack
- Python + FastAPI
- SQLAlchemy 2
- PostgreSQL (recommended deployment database)
- SQLite is used automatically for local first-run development if DATABASE_URL is not configured.

## Run locally
1. Install Python 3.11 or newer.
2. Create and activate a virtual environment.
3. Install dependencies: `pip install -r requirements.txt`
4. Copy `.env.example` to `.env` and configure DATABASE_URL for PostgreSQL when ready.
5. Run from this folder: `uvicorn app.main:app --reload`
6. Open `http://127.0.0.1:8000/docs` for interactive API documentation.

## Initial endpoints
- GET /api/v1/health
- GET /api/v1/banks?category=public
- GET /api/v1/loan-products
- GET /api/v1/rates?loan_product_id=1
- POST /api/v1/applications

## Important safety and production work still required
- This is a development foundation, not a production-ready lending or banking system.
- No Aadhaar numbers, OTPs, net-banking passwords, card PINs, or banking credentials are accepted or stored.
- The existing demo Aadhaar/OTP screen must remain clearly marked as a demo or be removed from the live application flow. Never use a fixed OTP as real verification.
- Rates are marked as demonstration data until verified against official bank sources, with source URL and verification date.
- Add authentication, authorization, rate limiting, audit logging, encryption, retention/deletion policy, privacy notice, and Alembic migrations before production.
- Loan eligibility output is informational only; it is not a bank approval or credit decision.
- Loan applications submitted here are only received by this application, not submitted to or approved by a bank.
