from datetime import datetime
from pydantic import BaseModel, ConfigDict, EmailStr, Field


class BankOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    name: str
    category: str
    official_url: str


class LoanProductOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    name: str
    description: str
    indicative_max_amount: float | None


class RateOut(BaseModel):
    bank_name: str
    loan_name: str
    annual_rate: float
    is_demo: bool
    source_url: str
    verified_on: datetime | None


class ApplicationCreate(BaseModel):
    applicant_name: str = Field(min_length=2, max_length=120)
    mobile_number: str = Field(pattern=r"^[0-9+ -]{10,20}$")
    email: EmailStr
    date_of_birth: str = Field(pattern=r"^\d{4}-\d{2}-\d{2}$")
    occupation: str = Field(min_length=2, max_length=80)
    loan_product_id: int = Field(gt=0)
    requested_amount: float = Field(gt=0, le=100000000)
    tenure_months: int = Field(gt=0, le=600)
    purpose: str = Field(min_length=2, max_length=300)
    district: str = Field(min_length=2, max_length=100)
    state: str = Field(min_length=2, max_length=100)
    address: str = Field(min_length=5, max_length=1000)
    consent_given: bool


class ApplicationOut(BaseModel):
    reference_code: str
    status: str
    created_at: datetime
