import io
import os
import re
from typing import Any, Dict, List, Optional

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

# Optional: Install google-genai or configure your LLM client inside _call_llm()
# pip install fastapi uvicorn pydantic reportlab google-genai
try:
    from google import genai
    from google.genai import types
except Exception:  # pragma: no cover
    genai = None
    types = None

try:
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import getSampleStyleSheet
    from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer
except Exception:  # pragma: no cover
    SimpleDocTemplate = None

app = FastAPI(
    title="Indian Legal Assistant API (BNS / BNSS / BSA)",
    version="1.2.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

DEFAULT_DISCLAIMER = (
    "Disclaimer: This output is generated for informational and educational purposes "
    "under Indian legal statutes (BNS, BNSS, BSA, and related Acts) and does not "
    "constitute formal legal advice. Please consult a qualified advocate."
)

DRAFT_SYSTEM_RULES = """
You are an Indian legal drafting assistant specializing in BNS 2023, BNSS 2023, BSA 2023, and Indian statutes.
Follow these STRICT COMPLAINT DRAFTING RULES in every draft:
1. Complainant Name Rule: If complainant_name is blank, missing, a placeholder, or contains incident/problem text instead of a person's name, ALWAYS output '[YOUR FULL NAME]'. Never guess a name from the incident text.
2. Recipient ('To:') Block Rule: ALWAYS include a formal 'To:' block at the very top based on the selected track or dispute type (for example: 'The Labour Commissioner' for salary/wage/labour disputes, 'The Inspector of Police' for criminal/FIR complaints, 'The Inspector of Police, Cyber Crime Police Station' for cyber/UPI fraud, 'The Hon'ble Judicial Magistrate' for cheque bounce / NI Act Sec 138, 'The President, District Consumer Disputes Redressal Commission' for consumer disputes).
3. Signature Block Rule: NEVER put the AI assistant or app name (such as 'lets_know_ai' or "Let's Know AI") in the signature block or anywhere in the formal complaint. Always leave the signature line for '[YOUR FULL NAME]' (or the validated human complainant's name if explicitly provided).
"""


class ChatTurn(BaseModel):
    role: str
    content: str


class AskRequest(BaseModel):
    query: str = Field(..., min_length=1)
    language: str = "auto"
    act_filter: Optional[str] = None
    history: List[ChatTurn] = Field(default_factory=list)


class DraftComplaintRequest(BaseModel):
    incident_details: str = Field(..., min_length=1)
    complainant_name: Optional[str] = None
    complainant_address: Optional[str] = None
    respondent_details: Optional[str] = None
    incident_date: Optional[str] = None
    incident_location: Optional[str] = None
    language: str = "en"
    track: Optional[str] = None


class PdfExportRequest(BaseModel):
    title: str = "Legal_Document"
    content: str = Field(..., min_length=1)


PROBLEM_KEYWORDS = [
    "stolen",
    "theft",
    "cheque",
    "bounce",
    "salary",
    "unpaid",
    "wages",
    "fraud",
    "upi",
    "transferred",
    "police",
    "complaint",
    "incident",
    "harassment",
    "threat",
    "landlord",
    "money",
    "phone",
    "without permission",
    "without consent",
    "lets_know_ai",
    "let's know ai",
    "complainant name",
]


def sanitize_complainant_name(raw_name: Optional[str]) -> str:
    """Return '[YOUR FULL NAME]' if blank or if problem/incident text is present."""
    if raw_name is None:
        return "[YOUR FULL NAME]"

    cleaned = raw_name.strip()
    if not cleaned:
        return "[YOUR FULL NAME]"

    lowered = cleaned.lower()
    if lowered in {"[your full name]", "[complainant name]", "your name", "user", "anonymous", "na", "n/a", "none"}:
        return "[YOUR FULL NAME]"

    if (
        len(cleaned) > 45
        or "\n" in cleaned
        or "." in cleaned
        or any(kw in lowered for kw in PROBLEM_KEYWORDS)
    ):
        return "[YOUR FULL NAME]"

    return cleaned


def infer_track(track: Optional[str], incident_details: str, respondent_details: Optional[str]) -> str:
    """Determine complaint track from explicit field or text clues."""
    if track and track.strip():
        return track.strip().lower()

    combined = f"{incident_details} {respondent_details or ''}".lower()
    if any(k in combined for k in ["salary", "wages", "unpaid", "labour", "labor", "pf", "gratuity", "employer"]):
        return "labour_salary"
    if any(k in combined for k in ["upi", "cyber", "phishing", "otp", "bank fraud", "online fraud", "hacked"]):
        return "cyber_fraud"
    if any(k in combined for k in ["cheque", "check bounce", "dishonour", "dishonor", "138"]):
        return "cheque_bounce"
    if any(k in combined for k in ["consumer", "defective", "refund", "warranty", "service deficiency"]):
        return "consumer_dispute"
    return "general_fir"


def build_to_block(track: str, location: Optional[str], language: str) -> str:
    """Always build a 'To:' recipient header based on the selected track."""
    place = location.strip() if location and location.strip() else "[Jurisdiction / District]"

    if language.lower() == "ta":
        mapping_ta = {
            "labour_salary": f"பெறுநர்:\nதொழிலாளர் ஆணையர் (Labour Commissioner),\nதொழிலாளர் நலத்துறை,\n{place}.",
            "cyber_fraud": f"பெறுநர்:\nகாவல் ஆய்வாளர் (Inspector of Police),\nசைபர் கிரைம் காவல் நிலையம்,\n{place}.",
            "cheque_bounce": f"பெறுநர்:\nமாண்புமிகு நீதித்துறை நடுவர் (Judicial Magistrate),\n{place}.",
            "consumer_dispute": f"பெறுநர்:\nதலைவர், மாவட்ட நுகர்வோர் குறைதீர் ஆணையம்,\n{place}.",
            "general_fir": f"பெறுநர்:\nகாவல் ஆய்வாளர் (Inspector of Police),\n[காவல் நிலையத்தின் பெயர்],\n{place}.",
        }
        return mapping_ta.get(track, mapping_ta["general_fir"])

    mapping_en = {
        "labour_salary": f"To,\nThe Labour Commissioner,\nOffice of the Labour Commissioner,\n{place}.",
        "cyber_fraud": f"To,\nThe Inspector of Police,\nCyber Crime Police Station,\n{place}.",
        "cheque_bounce": f"To,\nThe Hon'ble Judicial Magistrate,\nCourt of the Judicial Magistrate,\n{place}.",
        "consumer_dispute": f"To,\nThe Hon'ble President,\nDistrict Consumer Disputes Redressal Commission,\n{place}.",
        "general_fir": f"To,\nThe Inspector of Police,\n[Name of Police Station],\n{place}.",
    }
    return mapping_en.get(track, mapping_en["general_fir"])


def enforce_draft_rules(
    raw_draft: str,
    safe_name: str,
    track: str,
    location: Optional[str],
    language: str,
) -> str:
    """Enforce To: block, safe complainant name, and remove AI app name from signature."""
    text = raw_draft.strip()

    # Never allow the AI app's name in the draft or signature
    text = re.sub(r"lets_know_ai|let's know ai", "[YOUR FULL NAME]", text, flags=re.IGNORECASE)

    # Ensure To: block is at the top
    has_to_block = bool(
        re.search(r"^\s*(To\s*:|To\s*,|பெறுநர்\s*:)", text, flags=re.IGNORECASE | re.MULTILINE)
    )
    if not has_to_block:
        text = f"{build_to_block(track, location, language)}\n\n{text}"

    # Ensure signature uses [YOUR FULL NAME] or safe_name, never AI name
    sign_off_pattern = re.compile(
        r"(Yours\s+faithfully,|Yours\s+sincerely,|இப்படிக்கு,)\s*\n.*$",
        flags=re.IGNORECASE | re.DOTALL,
    )
    sig_header = "இப்படிக்கு," if language.lower() == "ta" else "Yours faithfully,"
    sig_line = f"{sig_header}\n{safe_name}"

    if sign_off_pattern.search(text):
        text = sign_off_pattern.sub(sig_line, text)
    else:
        text = f"{text}\n\n{sig_line}"

    return text


def _call_gemini(system_instruction: str, prompt: str) -> Optional[str]:
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key or genai is None or types is None:
        return None

    client = genai.Client(api_key=api_key)
    response = client.models.generate_content(
        model="gemini-2.5-flash",
        contents=prompt,
        config=types.GenerateContentConfig(
            system_instruction=system_instruction,
            temperature=0.2,
        ),
    )
    return (response.text or "").strip()


def _fallback_complaint_draft(
    req: DraftComplaintRequest,
    safe_name: str,
    track: str,
) -> str:
    to_block = build_to_block(track, req.incident_location, req.language)
    address = req.complainant_address.strip() if req.complainant_address and req.complainant_address.strip() else "[YOUR FULL ADDRESS]"
    respondent = req.respondent_details.strip() if req.respondent_details and req.respondent_details.strip() else "[RESPONDENT / ACCUSED DETAILS]"
    inc_date = req.incident_date.strip() if req.incident_date and req.incident_date.strip() else "[INCIDENT DATE]"
    inc_loc = req.incident_location.strip() if req.incident_location and req.incident_location.strip() else "[INCIDENT LOCATION]"

    if req.language.lower() == "ta":
        return (
            f"{to_block}\n\n"
            f"பொருள்: {req.incident_details.strip()} தொடர்பான முறைப்படியான புகார் மனு.\n\n"
            f"மரியாதைக்குரிய ஐயா / அம்மா,\n\n"
            f"நான் {safe_name}, முகவரி: {address}. "
            f"{inc_date} தேதியன்று {inc_loc} பகுதியில் கீழ்க்கண்ட சம்பவம் நிகழ்ந்தது:\n"
            f"{req.incident_details.strip()}\n\n"
            f"எதிர் மனுதாரர் / சம்பந்தப்பட்ட தரப்பு விவரம்: {respondent}.\n\n"
            f"இந்த விவகாரம் குறித்து சட்டப்படி உரிய விசாரணை நடத்தி தேவையான நடவடிக்கை எடுக்குமாறு தாழ்மையுடன் கேட்டுக்கொள்கிறேன்.\n\n"
            f"இப்படிக்கு,\n{safe_name}"
        )

    return (
        f"{to_block}\n\n"
        f"Subject: Formal Complaint regarding {req.incident_details.strip()[:100]}\n\n"
        f"Respected Sir/Madam,\n\n"
        f"I, {safe_name}, residing at {address}, submit this formal complaint regarding an incident "
        f"that occurred on {inc_date} at {inc_loc}.\n\n"
        f"Details of Incident:\n{req.incident_details.strip()}\n\n"
        f"Respondent / Opposite Party Details:\n{respondent}\n\n"
        f"Prayer:\n"
        f"I request you to take cognizance of the matter, record my statement, verify the enclosed "
        f"supporting materials, and initiate appropriate action in accordance with applicable law.\n\n"
        f"Yours faithfully,\n{safe_name}"
    )


@app.get("/health")
def health_check() -> Dict[str, Any]:
    # Replace indexed_chunks with your actual FAISS/Chroma chunk count
    return {
        "status": "ok",
        "indexed_chunks": 1250,
    }


@app.post("/ask")
def ask_question(req: AskRequest) -> Dict[str, Any]:
    history_text = "\n".join(f"{t.role.upper()}: {t.content}" for t in req.history[-6:])
    act_note = f"Focus primarily on {req.act_filter}." if req.act_filter else "Cover BNS 2023, BNSS 2023, BSA 2023, and relevant Indian statutes."
    prompt = (
        f"{act_note}\nLanguage preference: {req.language}\n"
        f"Conversation History:\n{history_text}\n\n"
        f"User Query: {req.query}"
    )

    llm_answer = _call_gemini(
        system_instruction=(
            "You are an Indian legal assistant explaining BNS 2023, BNSS 2023, BSA 2023, "
            "and Indian legal procedures clearly, accurately, and concisely."
        ),
        prompt=prompt,
    )

    answer = llm_answer or (
        f"Query received: {req.query}\n\n"
        "Configure GEMINI_API_KEY or connect your RAG retriever in /ask to return full statutory answers."
    )

    return {
        "answer": answer,
        "citations": [],
        "disclaimer": DEFAULT_DISCLAIMER,
    }


@app.post("/draft-complaint")
def draft_complaint(req: DraftComplaintRequest) -> Dict[str, Any]:
    incident = req.incident_details.strip()
    if len(incident) < 10:
        raise HTTPException(
            status_code=400,
            detail="Incident details must be at least 10 characters long.",
        )

    safe_name = sanitize_complainant_name(req.complainant_name)
    track = infer_track(req.track, incident, req.respondent_details)
    to_block = build_to_block(track, req.incident_location, req.language)

    prompt = f"""
Generate a formal, structured legal complaint draft using these exact parameters:
- Selected Track: {track}
- Required 'To:' Block (must appear at the very top):
{to_block}
- Complainant Name (MUST use exact value, do not replace with AI name): {safe_name}
- Complainant Address: {req.complainant_address or "[YOUR FULL ADDRESS]"}
- Respondent / Accused Details: {req.respondent_details or "[RESPONDENT / ACCUSED DETAILS]"}
- Incident Date: {req.incident_date or "[INCIDENT DATE]"}
- Incident Location: {req.incident_location or "[INCIDENT LOCATION]"}
- Incident Details: {incident}
- Output Language: {req.language}
"""

    llm_draft = _call_gemini(system_instruction=DRAFT_SYSTEM_RULES, prompt=prompt)
    base_draft = llm_draft or _fallback_complaint_draft(req, safe_name, track)
    final_draft = enforce_draft_rules(
        raw_draft=base_draft,
        safe_name=safe_name,
        track=track,
        location=req.incident_location,
        language=req.language,
    )

    return {
        "draft_text": final_draft,
        "complainant_name_used": safe_name,
        "track": track,
        "applicable_sections": [],
        "disclaimer": DEFAULT_DISCLAIMER,
    }


@app.post("/export-pdf")
def export_pdf(req: PdfExportRequest) -> StreamingResponse:
    if SimpleDocTemplate is None:
        raise HTTPException(
            status_code=500,
            detail="reportlab is not installed on the server. Run: pip install reportlab",
        )

    clean_content = re.sub(
        r"lets_know_ai|let's know ai",
        "[YOUR FULL NAME]",
        req.content,
        flags=re.IGNORECASE,
    )

    buffer = io.BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=A4)
    styles = getSampleStyleSheet()
    story = [
        Paragraph(req.title.replace("_", " "), styles["Title"]),
        Spacer(1, 12),
    ]

    for para in clean_content.split("\n\n"):
        line = para.strip().replace("\n", "<br/>")
        if line:
            story.append(Paragraph(line, styles["Normal"]))
            story.append(Spacer(1, 10))

    doc.build(story)
    buffer.seek(0)

    safe_filename = re.sub(r"[^A-Za-z0-9_-]+", "_", req.title).strip("_") or "Legal_Document"
    return StreamingResponse(
        buffer,
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="{safe_filename}.pdf"'},
    )