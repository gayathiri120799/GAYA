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
    reference = "BBI-" + secrets.token_hex(5).upper()
    application = models.LoanApplication(
        reference_code=reference,
        **payload.model_dump(),
    )
    db.add(application)
    db.flush()
    db.add(models.ApplicationStatusHistory(
        application_id=application.id,
        old_status=None,
        new_status="received",
        note="Application enquiry received.",
    ))
    db.commit()
    db.refresh(application)
    return application


@app.get("/api/v1/meta", tags=["System"])
def metadata():
    return {
        "currency": "INR",
        "rate_notice": "Interest rates are indicative. Confirm current terms directly with the bank.",
        "application_notice": "Submitting an enquiry does not mean a bank has received or approved a loan application.",
        "sensitive_data_notice": "Do not submit Aadhaar numbers, OTPs, passwords, card PINs or net-banking credentials.",
    }


@app.get("/api/v1/identity/aadhaar/status", tags=["Identity"])
def aadhaar_verification_status():
    """Report whether an authorised Aadhaar provider is configured.

    This starter deliberately does not accept Aadhaar numbers or OTPs.
    Enable a real verification flow only after provider approval,
    contractual onboarding, security review and a provider-specific adapter.
    """
    return {
        "available": False,
        "status": "not_configured",
        "provider": None,
        "message": (
            "Aadhaar verification is not enabled. "
            "No Aadhaar number, OTP or biometric data is collected."
        ),
    }


@app.post("/api/v1/identity/aadhaar/verify", tags=["Identity"])
def aadhaar_verification_unavailable():
    """Fail closed until an authorised provider adapter is implemented."""
    raise HTTPException(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        detail=(
            "Aadhaar verification is not configured. "
            "Use the selected bank's official KYC process."
        ),
    )
