"""Cleaning helpers: names, crawl keys, levels, fees and dates."""

from __future__ import annotations

import re
from datetime import date

from records import CITIES

DEFAULT_UG_CREDITS_PER_SEMESTER = 18
DEFAULT_MS_CREDITS_PER_SEMESTER = 9

_MONTHS = {m: i for i, m in enumerate(
    ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"], start=1)}


def clean_space(s: str | None) -> str | None:
    if s is None:
        return None
    s = re.sub(r"\s+", " ", s.replace("\xa0", " ")).strip()
    return s or None


def strip_city_suffix(name: str) -> str:
    """'TIMES University, Multan' -> 'TIMES University'."""
    # Only a trailing ", City" or "(City)" — never part of the name itself ("University of Lahore").
    for city in CITIES:
        name = re.sub(rf"(,\s*{city}|\s*\({city}\))\s*$", "", name, flags=re.I)
    return name.strip(" ,")


def norm_name(name: str) -> str:
    """Comparable form of a name: lowercase, '&' -> 'and', no punctuation."""
    s = name.lower().replace("&", " and ")
    s = re.sub(r"[^a-z0-9]+", " ", s)
    return re.sub(r"\s+", " ", s).strip()


def university_key(name: str, city: str) -> str:
    return f"{city.lower()}:{norm_name(strip_city_suffix(name))}"


def program_key(uni_key: str, level: str, name: str) -> str:
    return f"{uni_key}:{level.lower()}:{norm_name(name)}"


def level_of(program_name: str) -> str | None:
    """'UG', 'MS', or None for programs we don't list (PhD, diplomas)."""
    n = program_name.strip().lower()
    if re.match(r"^(ph\.?\s?d|doctor)", n) or "phd" in n.split():
        return None
    if re.match(r"^(diploma|certificate|associate degree|ad\b|adp\b)", n):
        return None
    if re.match(r"^(ms\b|m\.s\b|m\.?\s?phil|mphil|mba|emba|m\.?sc|me\b|m\.e\b|ma\b|m\.a\b|llm|master)", n):
        return "MS"
    return "UG"


# ───────────────────────────────── Fees ─────────────────────────────────

def parse_amount(text: str) -> int | None:
    """First rupee amount in a string: 'Rs. 12,000' -> 12000, 'PKR 45,800/-' -> 45800."""
    m = re.search(r"(?:rs\.?|pkr)\s*([\d,]+(?:\.\d+)?)", text, re.I) or re.search(r"([\d]{1,3}(?:,\d{3})+|\d{4,})", text)
    if not m:
        return None
    return int(float(m.group(1).replace(",", "")))


def fee_unit(text: str) -> str:
    t = text.lower()
    if "credit hour" in t or "per cr" in t or "/cr" in t:
        return "credit_hour"
    if any(k in t for k in ("per annum", "per year", "annual", "yearly")):
        return "year"
    return "semester"


def fee_per_semester(amount: int | None, unit: str, credits_per_semester: float | None = None,
                     level: str = "UG") -> int | None:
    """Normalise a published fee to an estimated per-semester PKR amount."""
    if amount is None or amount <= 0:
        return None
    if unit == "credit_hour":
        credits = credits_per_semester or (
            DEFAULT_MS_CREDITS_PER_SEMESTER if level == "MS" else DEFAULT_UG_CREDITS_PER_SEMESTER)
        return int(round(amount * credits, -2))
    if unit == "year":
        return int(round(amount / 2, -2))
    return int(amount)


# ───────────────────────────────── Dates ─────────────────────────────────

def parse_month_day(text: str, year: int) -> date | None:
    """'May 20 (Wed)' or '20 May' -> date(year, 5, 20)."""
    m = re.search(r"([A-Za-z]{3})[a-z]*\.?\s+(\d{1,2})", text) or None
    if m and m.group(1).lower()[:3] in _MONTHS:
        return date(year, _MONTHS[m.group(1).lower()[:3]], int(m.group(2)))
    m = re.search(r"(\d{1,2})\s+([A-Za-z]{3})", text)
    if m and m.group(2).lower()[:3] in _MONTHS:
        return date(year, _MONTHS[m.group(2).lower()[:3]], int(m.group(1)))
    return None


def parse_range(text: str, year: int) -> tuple[date | None, date | None]:
    """'May 20 (Wed) - Jun 30 (Tue)' -> (May 20, Jun 30)."""
    parts = re.split(r"\s+[-–]\s+|\s+to\s+", text, maxsplit=1)
    start = parse_month_day(parts[0], year)
    end = parse_month_day(parts[1], year) if len(parts) > 1 else None
    if start and end and end < start:  # range crosses new year
        end = date(year + 1, end.month, end.day)
    return start, end


def parse_long_date(text: str) -> date | None:
    """'January 27, 2027' -> date(2027, 1, 27)."""
    m = re.search(r"([A-Za-z]{3,9})\s+(\d{1,2}),?\s+(\d{4})", text)
    if m and m.group(1).lower()[:3] in _MONTHS:
        return date(int(m.group(3)), _MONTHS[m.group(1).lower()[:3]], int(m.group(2)))
    return None


def truncate(text: str | None, limit: int = 700) -> str | None:
    text = clean_space(text)
    if not text or len(text) <= limit:
        return text
    cut = text[:limit].rsplit(" ", 1)[0]
    return cut.rstrip(",;:") + "…"
