import os
import secrets
from datetime import datetime, timezone
from fastapi import Depends, FastAPI, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import func, or_, select, text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, joinedload
from .database import get_db
from . import models, schemas

API_VERSION = "1.0.0"
app = FastAPI(
    title="Bank Bridge India API",
    version=API_VERSION,
    description="Shared information API for Bank Bridge India website and Flutter app. Rates are informational and may be demonstrations.",
    contact={"name": "Bank Bridge India"},
)

origins = [x.strip() for x in os.getenv(
    "CORS_ORIGINS",
    "https://gayathiri120799.github.io,http://localhost:3000,http://localhost:5173",
).split(",") if x.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type"],
)


@app.get("/", tags=["System"])
def root():
    return {"service": "Bank Bridge India API", "docs": "/docs", "health": "/api/v1/health"}


@app.get("/api/v1/health", tags=["System"])
def health(db: Session = Depends(get_db)):
    try:
        db.execute(text("SELECT 1"))
        return {"status": "ok", "database": "connected", "version": API_VERSION}
    except SQLAlchemyError:
        raise HTTPException(status_code=503, detail="Database unavailable")


@app.get("/api/v1/banks", response_model=schemas.PaginatedBanks, tags=["Banks"])
def list_banks(
    category: str | None = Query(default=None, pattern=r"^(public|private|rrb|cooperative|small_finance)$"),
    search: str | None = Query(default=None, min_length=2, max_length=100),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=20, ge=1, le=100),
    db: Session = Depends(get_db),
):
    query = select(models.Bank).where(models.Bank.is_active.is_(True))
    if category:
        query = query.where(models.Bank.category == category)
    if search:
        query = query.where(models.Bank.name.ilike(f"%{search.strip()}%"))
    total = db.scalar(select(func.count()).select_from(query.subquery())) or 0
    items = db.scalars(query.order_by(models.Bank.name).offset((page - 1) * page_size).limit(page_size)).all()
    return {"items": items, "total": total, "page": page, "page_size": page_size}


@app.get("/api/v1/bank-integrations", response_model=list[schemas.BankIntegrationOut], tags=["Bank Integrations"])
def bank_integrations(db: Session = Depends(get_db)):
    """Return every bank in the directory and its current integration readiness."""
    rows = db.execute(
        select(models.Bank, models.BankIntegration)
        .outerjoin(models.BankIntegration, models.BankIntegration.bank_id == models.Bank.id)
        .where(models.Bank.is_active.is_(True))
        .order_by(models.Bank.name)
    ).all()
    return [
        {
            "bank_id": bank.id,
            "bank_name": bank.name,
            "category": bank.category,
            "integration_status": integration.integration_status if integration else "not_connected",
            "integration_type": integration.integration_type if integration else "bank_direct_api",
            "partner_portal_url": integration.partner_portal_url if integration else None,
            "api_documentation_url": integration.api_documentation_url if integration else None,
            "last_verified_at": integration.last_verified_at if integration else None,
            "public_status_note": integration.public_status_note if integration else "Bank partnership/API access has not been activated.",
        }
        for bank, integration in rows
    ]


@app.get("/api/v1/identity/providers", response_model=list[schemas.IdentityProviderOut], tags=["Identity"])
def identity_providers(db: Session = Depends(get_db)):
    """Show the configured identity pathways and their real authorisation state."""
    return db.scalars(
        select(models.IdentityProvider).order_by(models.IdentityProvider.provider_type, models.IdentityProvider.provider_name)
    ).all()


@app.get("/api/v1/loan-products", response_model=list[schemas.LoanProductOut], tags=["Loans"])
def list_loan_products(db: Session = Depends(get_db)):
    query = select(models.LoanProduct).where(models.LoanProduct.is_active.is_(True)).order_by(models.LoanProduct.name)
    return db.scalars(query).all()


@app.get("/api/v1/rates", response_model=list[schemas.RateOut], tags=["Rates"])
def compare_rates(
    loan_product_id: int = Query(gt=0),
    include_demo: bool = Query(default=True),
    db: Session = Depends(get_db),
):
    now = datetime.now(timezone.utc)
    query = (
        select(models.BankLoanOffer)
        .join(models.BankLoanOffer.bank)
        .join(models.BankLoanOffer.loan_product)
        .where(
            models.BankLoanOffer.loan_product_id == loan_product_id,
            models.BankLoanOffer.is_active.is_(True),
            models.Bank.is_active.is_(True),
            models.LoanProduct.is_active.is_(True),
            or_(models.BankLoanOffer.valid_until.is_(None), models.BankLoanOffer.valid_until >= datetime.now(timezone.utc)),
        )
        .options(joinedload(models.BankLoanOffer.bank), joinedload(models.BankLoanOffer.loan_product))
    )
    if not include_demo:
        query = query.where(models.BankLoanOffer.is_demo.is_(False))
    rows = db.scalars(query.order_by(models.BankLoanOffer.annual_rate.asc())).all()
    result = []
    for row in rows:
        result.append({
            "id": row.id,
            "bank_name": row.bank.name,
            "bank_category": row.bank.category,
            "loan_name": row.loan_product.name,
            "annual_rate": row.annual_rate,
            "rate_type": row.rate_type,
            "min_amount": row.min_amount,
            "max_amount": row.max_amount,
            "tenure_min_months": row.tenure_min_months,
            "tenure_max_months": row.tenure_max_months,
            "is_demo": row.is_demo,
            "source_url": row.source_url,
            "verified_on": row.verified_on,
            "valid_until": row.valid_until,
        })
    return result


@app.post("/api/v1/applications", response_model=schemas.ApplicationOut, status_code=status.HTTP_201_CREATED, tags=["Applications"])
def create_application(payload: schemas.ApplicationCreate, db: Session = Depends(get_db)):
    if not payload.consent_given:
        raise HTTPException(status_code=400, detail="Applicant consent is required.")
    product = db.get(models.LoanProduct, payload.loan_product_id)
    if product is None or not product.is_active:
        raise HTTPException(status_code=404, detail="Loan product not found.")
    selected_ids = sorted(set(payload.target_bank_ids))
    if selected_ids and not payload.share_with_selected_banks_consent:
        raise HTTPException(status_code=400, detail="Separate consent to share this enquiry with the selected bank(s) is required.")
    if selected_ids:
        active_banks = db.scalars(
            select(models.Bank).where(
                models.Bank.id.in_(selected_ids),
                models.Bank.is_active.is_(True),
            )
        ).all()
        if len(active_banks) != len(selected_ids):
            raise HTTPException(status_code=400, detail="One or more selected banks are invalid or inactive.")
    reference = "BBI-" + secrets.token_hex(5).upper()
    application_data = payload.model_dump(exclude={"target_bank_ids", "share_with_selected_banks_consent"})
    application = models.LoanApplication(reference_code=reference, **application_data)
    db.add(application)
    db.flush()
    db.add(models.ApplicationStatusHistory(
        application_id=application.id,
        old_status=None,
        new_status="received",
        note="Enquiry received by Bank Bridge India; this is not a bank submission.",
    ))
    db.add(models.ApplicantConsent(
        application_id=application.id,
        purpose="application_processing",
        consent_text_version="bbi-application-v1",
        granted=True,
        captured_via="api",
    ))
    if selected_ids:
        for bank_id in selected_ids:
            db.add(models.ApplicantConsent(
                application_id=application.id,
                bank_id=bank_id,
                purpose="share_with_bank",
                consent_text_version="bbi-bank-sharing-v1",
                granted=True,
                captured_via="api",
            ))
    for bank_id in selected_ids:
        db.add(models.ApplicationBankRoute(
            application_id=application.id,
            bank_id=bank_id,
            route_status="not_connected",
            status_note="Not submitted: direct bank partnership/API integration is not active.",
        ))
    db.commit()
    db.refresh(application)
    return application


@app.get("/api/v1/applications/{reference_code}", response_model=schemas.ApplicationTrackingOut, tags=["Applications"])
def track_application(
    reference_code: str,
    email: str = Query(min_length=5, max_length=254),
    db: Session = Depends(get_db),
):
    """Track an enquiry using its reference and the applicant email address."""
    application = db.scalar(
        select(models.LoanApplication).where(
            models.LoanApplication.reference_code == reference_code,
            func.lower(models.LoanApplication.email) == email.strip().lower(),
        )
    )
    if application is None:
        raise HTTPException(status_code=404, detail="Application not found.")
    routes = db.execute(
        select(models.ApplicationBankRoute, models.Bank)
        .join(models.Bank, models.Bank.id == models.ApplicationBankRoute.bank_id)
        .where(models.ApplicationBankRoute.application_id == application.id)
        .order_by(models.Bank.name)
    ).all()
    return {
        "reference_code": application.reference_code,
        "status": application.status,
        "created_at": application.created_at,
        "bank_routes": [
            {
                "bank_id": route.bank_id,
                "bank_name": bank.name,
                "route_status": route.route_status,
                "bank_reference": route.bank_reference,
                "submitted_at": route.submitted_at,
                "status_note": route.status_note,
            }
            for route, bank in routes
        ],
    }


@app.get("/api/v1/meta", tags=["System"])
def metadata():
    return {
        "currency": "INR",
        "rate_notice": "Interest rates are indicative. Confirm current terms directly with the bank.",
        "application_notice": "Submitting an enquiry does not mean a bank has received or approved a loan application.",
        "sensitive_data_notice": "Do not submit Aadhaar numbers, OTPs, passwords, card PINs or net-banking credentials.",
    }
