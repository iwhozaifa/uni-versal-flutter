"""Plain data records the crawler produces, before they are written to Supabase."""

from __future__ import annotations

from dataclasses import asdict, dataclass, field
from datetime import date

CITIES = ("Islamabad", "Lahore", "Multan")


@dataclass
class UniversityRecord:
    name: str
    city: str
    sector: str | None = None  # "Public" / "Private"
    website: str | None = None
    address: str | None = None
    image_url: str | None = None
    hec_id: str | None = None
    source_url: str | None = None
    scholarships: str | None = None

    def row(self) -> dict:
        """Columns written to the `universities` table."""
        d = asdict(self)
        return {k: v for k, v in d.items() if v is not None}


@dataclass
class ProgramRecord:
    name: str
    level: str  # "UG" or "MS"
    discipline: str | None = None
    duration: str | None = None
    eligibility: str | None = None
    curriculum: list[str] = field(default_factory=list)
    fee_per_semester_pkr: int | None = None
    fee_raw: str | None = None
    admission_open: date | None = None
    admission_deadline: date | None = None
    expected_opening: str | None = None
    scholarships: str | None = None
    source_url: str | None = None

    def row(self) -> dict:
        """Columns written to the `programs` table (dates as ISO strings)."""
        d = asdict(self)
        for k in ("admission_open", "admission_deadline"):
            if d[k] is not None:
                d[k] = d[k].isoformat()
        if not d["curriculum"]:
            d.pop("curriculum")
        return {k: v for k, v in d.items() if v is not None}
