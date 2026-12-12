from datetime import datetime, timezone
from decimal import Decimal
from sqlalchemy import Boolean, CheckConstraint, Date, DateTime, ForeignKey, Index, Integer, Numeric, String, Text, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship
from .database import Base


def utc_now():
    return datetime.now(timezone.utc)


class Bank(Base):
    __tablename__ = "banks"
    __table_args__ = (CheckConstraint("category IN ('public', 'private', 'rrb', 'cooperative', 'small_finance')", name="ck_banks_category"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(160), unique=True, index=True)
    category: Mapped[str] = mapped_column(String(30), index=True)
    official_url: Mapped[str] = mapped_column(String(500))
    customer_care_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, onupdate=utc_now, nullable=False)
    offers: Mapped[list["BankLoanOffer"]] = relationship(back_populates="bank")


class LoanProduct(Base):
    __tablename__ = "loan_products"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(80), unique=True, index=True)
    slug: Mapped[str] = mapped_column(String(90), unique=True, index=True)
    description: Mapped[str] = mapped_column(Text, default="", nullable=False)
    indicative_max_amount: Mapped[Decimal | None] = mapped_column(Numeric(14, 2), nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
    offers: Mapped[list["BankLoanOffer"]] = relationship(back_populates="loan_product")


class BankLoanOffer(Base):
    __tablename__ = "bank_loan_offers"
    __table_args__ = (
        CheckConstraint("annual_rate >= 0 AND annual_rate <= 100", name="ck_offer_rate_range"),
        CheckConstraint("min_amount IS NULL OR min_amount >= 0", name="ck_offer_min_amount"),
        CheckConstraint("max_amount IS NULL OR max_amount >= 0", name="ck_offer_max_amount"),
        UniqueConstraint("bank_id", "loan_product_id", "source_url", name="uq_offer_source"),
        Index("ix_offer_product_active_rate", "loan_product_id", "is_active", "annual_rate"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    bank_id: Mapped[int] = mapped_column(ForeignKey("banks.id", ondelete="CASCADE"), nullable=False)
    loan_product_id: Mapped[int] = mapped_column(ForeignKey("loan_products.id", ondelete="CASCADE"), nullable=False)
    annual_rate: Mapped[Decimal] = mapped_column(Numeric(5, 2), nullable=False)
    rate_type: Mapped[str] = mapped_column(String(30), default="starting_from", nullable=False)
    min_amount: Mapped[Decimal | None] = mapped_column(Numeric(14, 2), nullable=True)
    max_amount: Mapped[Decimal | None] = mapped_column(Numeric(14, 2), nullable=True)
    tenure_min_months: Mapped[int | None] = mapped_column(Integer, nullable=True)
    tenure_max_months: Mapped[int | None] = mapped_column(Integer, nullable=True)
    source_url: Mapped[str] = mapped_column(String(500), nullable=False)
    verified_on: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    valid_until: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    is_demo: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    bank: Mapped[Bank] = relationship(back_populates="offers")
    loan_product: Mapped[LoanProduct] = relationship(back_populates="offers")


class LoanApplication(Base):
    """Minimal lead record. Never store Aadhaar, OTPs, bank credentials or full address."""
    __tablename__ = "loan_applications"
    __table_args__ = (
        CheckConstraint("requested_amount > 0", name="ck_application_amount_positive"),
        CheckConstraint("tenure_months BETWEEN 1 AND 600", name="ck_application_tenure"),
        Index("ix_application_created_status", "created_at", "status"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    reference_code: Mapped[str] = mapped_column(String(24), unique=True, index=True, nullable=False)
    applicant_name: Mapped[str] = mapped_column(String(120), nullable=False)
    mobile_number: Mapped[str] = mapped_column(String(20), nullable=False)
    email: Mapped[str] = mapped_column(String(254), nullable=False)
    state: Mapped[str] = mapped_column(String(100), nullable=False)
    district: Mapped[str] = mapped_column(String(100), nullable=False)
    occupation: Mapped[str] = mapped_column(String(80), nullable=False)
    loan_product_id: Mapped[int] = mapped_column(ForeignKey("loan_products.id"), nullable=False)
    requested_amount: Mapped[Decimal] = mapped_column(Numeric(14, 2), nullable=False)
    tenure_months: Mapped[int] = mapped_column(Integer, nullable=False)
    purpose: Mapped[str] = mapped_column(String(300), nullable=False)
    consent_given: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    status: Mapped[str] = mapped_column(String(30), default="received", nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
    loan_product: Mapped[LoanProduct] = relationship()


class ApplicationStatusHistory(Base):
    __tablename__ = "application_status_history"

    id: Mapped[int] = mapped_column(primary_key=True)
    application_id: Mapped[int] = mapped_column(ForeignKey("loan_applications.id", ondelete="CASCADE"), index=True)
    old_status: Mapped[str | None] = mapped_column(String(30), nullable=True)
    new_status: Mapped[str] = mapped_column(String(30), nullable=False)
    note: Mapped[str | None] = mapped_column(String(500), nullable=True)
    changed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)


class BankIntegration(Base):
    """Per-bank onboarding and connector readiness. Never store API secrets here."""
    __tablename__ = "bank_integrations"
    __table_args__ = (
        CheckConstraint(
            "integration_status IN ('not_connected', 'onboarding', 'sandbox', 'production', 'suspended')",
            name="ck_bank_integration_status",
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    bank_id: Mapped[int] = mapped_column(ForeignKey("banks.id", ondelete="CASCADE"), unique=True, nullable=False)
    integration_status: Mapped[str] = mapped_column(String(30), default="not_connected", nullable=False)
    integration_type: Mapped[str] = mapped_column(String(40), default="bank_direct_api", nullable=False)
    partner_portal_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    api_documentation_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    last_verified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    public_status_note: Mapped[str] = mapped_column(String(500), default="Bank partnership/API access has not been activated.", nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, onupdate=utc_now, nullable=False)


class ApplicationBankRoute(Base):
    """Tracks intended lender routing separately from actual bank submission."""
    __tablename__ = "application_bank_routes"
    __table_args__ = (
        UniqueConstraint("application_id", "bank_id", name="uq_application_bank_route"),
        CheckConstraint(
            "route_status IN ('not_connected', 'ready_for_review', 'submitted', 'acknowledged', 'rejected', 'failed')",
            name="ck_application_bank_route_status",
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    application_id: Mapped[int] = mapped_column(ForeignKey("loan_applications.id", ondelete="CASCADE"), nullable=False, index=True)
    bank_id: Mapped[int] = mapped_column(ForeignKey("banks.id", ondelete="RESTRICT"), nullable=False, index=True)
    route_status: Mapped[str] = mapped_column(String(30), default="not_connected", nullable=False)
    bank_reference: Mapped[str | None] = mapped_column(String(120), nullable=True)
    submitted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    last_status_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
    status_note: Mapped[str] = mapped_column(String(500), default="Not submitted: bank integration is not active.", nullable=False)


class IdentityProvider(Base):
    """Registry of legally authorised identity-verification providers. Secrets live outside the DB."""
    __tablename__ = "identity_providers"
    __table_args__ = (
        CheckConstraint(
            "provider_type IN ('bank_managed_ekyc', 'uidai_authorised_partner', 'offline_aadhaar')",
            name="ck_identity_provider_type",
        ),
        CheckConstraint(
            "authorization_status IN ('not_configured', 'due_diligence', 'sandbox', 'production', 'suspended')",
            name="ck_identity_provider_authorization",
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    provider_name: Mapped[str] = mapped_column(String(160), nullable=False)
    provider_type: Mapped[str] = mapped_column(String(40), nullable=False)
    authorization_status: Mapped[str] = mapped_column(String(30), default="not_configured", nullable=False)
    partner_entity_name: Mapped[str | None] = mapped_column(String(160), nullable=True)
    official_documentation_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    public_status_note: Mapped[str] = mapped_column(String(500), default="No authorised provider is configured.", nullable=False)
    last_verified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, onupdate=utc_now, nullable=False)


class ApplicantConsent(Base):
    """Purpose-specific consent evidence; do not store Aadhaar, OTP or biometric payloads."""
    __tablename__ = "applicant_consents"
    __table_args__ = (
        CheckConstraint(
            "purpose IN ('application_processing', 'identity_verification', 'share_with_bank')",
            name="ck_applicant_consent_purpose",
        ),
        Index("ix_consent_application_purpose", "application_id", "purpose"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    application_id: Mapped[int] = mapped_column(ForeignKey("loan_applications.id", ondelete="CASCADE"), nullable=False)
    bank_id: Mapped[int | None] = mapped_column(ForeignKey("banks.id", ondelete="RESTRICT"), nullable=True)
    purpose: Mapped[str] = mapped_column(String(40), nullable=False)
    consent_text_version: Mapped[str] = mapped_column(String(40), nullable=False)
    granted: Mapped[bool] = mapped_column(Boolean, nullable=False)
    captured_via: Mapped[str] = mapped_column(String(30), default="web", nullable=False)
    granted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class IdentityVerificationSession(Base):
    """Metadata only. Aadhaar number, OTP, PID block and biometrics must never enter this table."""
    __tablename__ = "identity_verification_sessions"
    __table_args__ = (
        CheckConstraint(
            "verification_method IN ('bank_managed_ekyc', 'uidai_authorised_partner', 'offline_aadhaar')",
            name="ck_identity_session_method",
        ),
        CheckConstraint(
            "status IN ('initiated', 'pending_user', 'verified', 'failed', 'expired', 'cancelled')",
            name="ck_identity_session_status",
        ),
        Index("ix_identity_session_application_status", "application_id", "status"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    application_id: Mapped[int] = mapped_column(ForeignKey("loan_applications.id", ondelete="CASCADE"), nullable=False)
    provider_id: Mapped[int] = mapped_column(ForeignKey("identity_providers.id", ondelete="RESTRICT"), nullable=False)
    verification_method: Mapped[str] = mapped_column(String(40), nullable=False)
    status: Mapped[str] = mapped_column(String(30), default="initiated", nullable=False)
    provider_transaction_ref: Mapped[str | None] = mapped_column(String(160), nullable=True, unique=True)
    result_code: Mapped[str | None] = mapped_column(String(80), nullable=True)
    result_summary: Mapped[str | None] = mapped_column(String(300), nullable=True)
    initiated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
    verified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    expires_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
