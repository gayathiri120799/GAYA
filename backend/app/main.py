import os
import secrets
from fastapi import Depends, FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload
from .database import Base, engine, get_db
from . import models, schemas

# Development convenience only. Use Alembic migrations for production deployments.
Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="Bank Bridge India API",
    version="0.1.0",
    description="Shared API for the Bank Bridge India website and Flutter application.",
)

origins = [
    origin.strip()
    for origin in os.getenv(
        "CORS_ORIGINS",
        "https://gayathiri120799.github.io,http://localhost:3000,http://localhost:5173",
    ).split(",")
    if origin.strip()
]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type", "Authorization"],
)


@app.get("/api/v1/health")
def health():
    return {"status": "ok", "service": "Bank Bridge India API", "version": "0.1.0"}


@app.get("/api/v1/banks", response_model=list[schemas.BankOut])
def list_banks(category: str | None = Query(default=None), db: Session = Depends(get_db)):
    query = select(models.Bank).where(models.Bank.is_active.is_(True))
    if category:
        if category not in {"public", "private", "rrb"}:
            raise HTTPException(status_code=400, detail="Invalid bank category.")
        query = query.where(models.Bank.category == category)
    return db.scalars(query.order_by(models.Bank.name)).all()


@app.get("/api/v1/loan-products", response_model=list[schemas.LoanProductOut])
def list_loan_products(db: Session = Depends(get_db)):
    query = select(models.LoanProduct).where(models.LoanProduct.is_active.is_(True))
    return db.scalars(query.order_by(models.LoanProduct.name)).all()


@app.get("/api/v1/rates", response_model=list[schemas.RateOut])
def compare_rates(loan_product_id: int, db: Session = Depends(get_db)):
    query = (
        select(models.IndicativeRate)
        .options(joinedload(models.IndicativeRate.bank), joinedload(models.IndicativeRate.loan_product))
        .where(models.IndicativeRate.loan_product_id == loan_product_id)
        .order_by(models.IndicativeRate.annual_rate)
    )
    rows = db.scalars(query).all()
    return [
        {
            "bank_name": row.bank.name,
            "loan_name": row.loan_product.name,
            "annual_rate": float(row.annual_rate),
            "is_demo": row.is_demo,
            "source_url": row.source_url,
            "verified_on": row.verified_on,
        }
        for row in rows
    ]


@app.post("/api/v1/applications", response_model=schemas.ApplicationOut, status_code=201)
def create_application(payload: schemas.ApplicationCreate, db: Session = Depends(get_db)):
    if not payload.consent_given:
        raise HTTPException(status_code=400, detail="Applicant consent is required.")
    product = db.get(models.LoanProduct, payload.loan_product_id)
    if product is None or not product.is_active:
        raise HTTPException(status_code=404, detail="Loan product not found.")
    reference = "BBI-" + secrets.token_hex(4).upper()
    application = models.LoanApplication(
        reference_code=reference,
        **payload.model_dump(),
    )
    db.add(application)
    db.commit()
    db.refresh(application)
    return application
