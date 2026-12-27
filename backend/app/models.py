from typing import Literal
from pydantic import BaseModel, Field


class LegalQueryRequest(BaseModel):
    query: str = Field(..., min_length=2, description="User legal question or situation in Tamil or English")
    language: Literal["auto", "en", "ta"] = Field(default="auto", description="Response language: auto, en, or ta")
    act_filter: str | None = Field(default=None, description="Optional filter like BNS, BNSS, or BSA")
    top_k: int = Field(default=5, ge=1, le=10)


class ComplaintDraftRequest(BaseModel):
    incident_details: str = Field(..., min_length=10, description="Description of the incident or dispute")
    complainant_name: str = Field(default="[Complainant Name]")
    complainant_address: str = Field(default="[Complainant Address]")
    respondent_details: str = Field(default="[Accused / Respondent Details]")
    incident_date: str = Field(default="[Date of Incident]")
    incident_location: str = Field(default="[Location of Incident]")
    language: Literal["en", "ta"] = Field(default="en", description="Draft language: en or ta")
    top_k: int = Field(default=6, ge=1, le=10)


class CitationItem(BaseModel):
    act: str
    section_number: str
    section_title: str
    source_label: str
    score: float


class LegalQueryResponse(BaseModel):
    answer: str
    language_used: str
    citations: list[CitationItem]
    disclaimer: str


class ComplaintDraftResponse(BaseModel):
    draft_text: str
    applicable_sections: list[CitationItem]
    disclaimer: str