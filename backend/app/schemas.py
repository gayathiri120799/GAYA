from datetime import datetime
from decimal import Decimal
from pydantic import BaseModel, ConfigDict, EmailStr, Field, HttpUrl, field_validator


class BankOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    name: str
    category: str
    official_url: str
    customer_care_url: str | None
    is_active: bool


class LoanProductOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    name: str
    slug: str
    description: str
    indicative_max_amount: Decimal | None


class RateOut(BaseModel):
    id: int
    bank_name: str
    bank_category: str
    loan_name: str
    annual_rate: Decimal
    rate_type: str
    min_amount: Decimal | None
    max_amount: Decimal | None
    tenure_min_months: int | None
    tenure_max_months: int | None
    is_demo: bool
    source_url: str
    verified_on: datetime | None
    valid_until: datetime | None


class ApplicationCreate(BaseModel):
    applicant_name: str = Field(min_length=2, max_length=120)
    mobile_number: str = Field(pattern=r"^[0-9+ -]{10,20}$")
    email: EmailStr
    occupation: str = Field(min_length=2, max_length=80)
    loan_product_id: int = Field(gt=0)
    requested_amount: Decimal = Field(gt=0, le=Decimal("100000000"))
    tenure_months: int = Field(ge=1, le=600)
    purpose: str = Field(min_length=2, max_length=300)
    district: str = Field(min_length=2, max_length=100)
    state: str = Field(min_length=2, max_length=100)
    consent_given: bool
    target_bank_ids: list[int] = Field(default_factory=list, max_length=20)
    share_with_selected_banks_consent: bool = False

    @field_validator("applicant_name", "occupation", "purpose", "district", "state")
    @classmethod
    def strip_text(cls, value: str) -> str:
        return value.strip()


class ApplicationOut(BaseModel):
    reference_code: str
    status: str
    created_at: datetime


class PaginatedBanks(BaseModel):
    items: list[BankOut]
    total: int
    page: int
    page_size: int


class BankIntegrationOut(BaseModel):
    bank_id: int
    bank_name: str
    category: str
    integration_status: str
    integration_type: str
    partner_portal_url: str | None
    api_documentation_url: str | None
    last_verified_at: datetime | None
    public_status_note: str


class ApplicationRouteOut(BaseModel):
    bank_id: int
    bank_name: str
    route_status: str
    bank_reference: str | None
    submitted_at: datetime | None
    status_note: str


class ApplicationTrackingOut(BaseModel):
    reference_code: str
    status: str
    created_at: datetime
    bank_routes: list[ApplicationRouteOut]


class IdentityProviderOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    provider_name: str
    provider_type: str
    authorization_status: str
    partner_entity_name: str | None
    official_documentation_url: str | None
    public_status_note: str
    last_verified_at: datetime | None
