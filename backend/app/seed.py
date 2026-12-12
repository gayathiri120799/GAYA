"""Seed the initial loan catalogue. Safe to run more than once."""
from sqlalchemy import select
from .database import Base, SessionLocal, engine
from .models import LoanProduct

LOAN_PRODUCTS = [
    ("Home", "Home purchase, construction or improvement loan information."),
    ("Personal", "Personal loan information and repayment planning."),
    ("Education", "Education loan information for eligible study expenses."),
    ("Agriculture", "Agriculture and allied activity loan information."),
    ("Vehicle", "Vehicle purchase loan information."),
    ("Business", "Business and small enterprise loan information."),
    ("Gold", "Gold loan information. Terms depend on the lender."),
]


def seed():
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        for name, description in LOAN_PRODUCTS:
            existing = db.scalar(select(LoanProduct).where(LoanProduct.name == name))
            if existing is None:
                db.add(LoanProduct(name=name, description=description, is_active=True))
        db.commit()


if __name__ == "__main__":
    seed()
    print("Bank Bridge India loan products are ready.")
