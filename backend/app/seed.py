"""Seed the loan catalogue. Safe to run repeatedly."""
from sqlalchemy import select
from .database import Base, SessionLocal, engine
from . import models

LOAN_PRODUCTS = [
    ("Agriculture", "agriculture", "Agriculture and allied activity loan information."),
    ("Business", "business", "Business and small enterprise loan information."),
    ("Education", "education", "Education loan information for eligible study expenses."),
    ("Gold", "gold", "Gold loan information. Terms depend on the lender."),
    ("Home", "home", "Home purchase, construction or improvement loan information."),
    ("Personal", "personal", "Personal loan information and repayment planning."),
    ("Vehicle", "vehicle", "Vehicle purchase loan information."),
]


def seed():
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        for name, slug, description in LOAN_PRODUCTS:
            existing = db.scalar(select(models.LoanProduct).where(models.LoanProduct.slug == slug))
            if existing is None:
                db.add(models.LoanProduct(name=name, slug=slug, description=description, is_active=True))
        db.flush()
        # Every verified bank in the directory gets an explicit integration state.
        for bank in db.scalars(select(models.Bank)).all():
            integration = db.scalar(
                select(models.BankIntegration).where(models.BankIntegration.bank_id == bank.id)
            )
            if integration is None:
                db.add(models.BankIntegration(
                    bank_id=bank.id,
                    integration_status="not_connected",
                    public_status_note="Partnership/API access has not been activated.",
                ))
        db.commit()


if __name__ == "__main__":
    seed()
    print("Bank Bridge India loan catalogue seeded.")
