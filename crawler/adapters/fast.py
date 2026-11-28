"""FAST — National University of Computer & Emerging Sciences (HEC city: Islamabad).

Pages used:
  /Degree-Programs                 → list of /Program/<code> links
  /Program/<code>                  → title (h2.captions), study plan table, total credit hours
  /Admissions/FeeStructure         → tuition per credit hour for BS and MS
  /Admissions/EligibilityCriteria  → numbered sections per program family
  /Admissions/Schedule             → application window per level
"""

from __future__ import annotations

import logging
import re
from datetime import date
from urllib.parse import urljoin

from bs4 import BeautifulSoup

from fetch import Fetcher, text_lines
from normalize import clean_space, fee_per_semester, level_of, parse_amount, parse_range, truncate
from records import ProgramRecord

from .base import Adapter

log = logging.getLogger("crawler.fast")

BASE = "https://www.nu.edu.pk"


def parse_program_links(html: str) -> list[str]:
    soup = BeautifulSoup(html, "html.parser")
    links = []
    for a in soup.find_all("a", href=True):
        m = re.search(r"/Program/([^\"'?#]+)$", a["href"])
        if m and not m.group(1).lower().startswith("phd"):
            url = urljoin(BASE, a["href"])
            if url not in links:
                links.append(url)
    return links


def parse_fees(html: str) -> dict[str, tuple[int, str]]:
    """{'UG': (12000, 'Rs. 12,000 per credit hour'), 'MS': (...)}."""
    lines = text_lines(BeautifulSoup(html, "html.parser"))
    fees: dict[str, tuple[int, str]] = {}
    for i, line in enumerate(lines[:-1]):
        nxt = lines[i + 1]
        amount = parse_amount(nxt) if re.search(r"rs", nxt, re.I) else None
        if amount is None:
            continue
        if re.fullmatch(r"(BBA\s*/\s*)?BS", line, re.I) and "UG" not in fees:
            fees["UG"] = (amount, f"{nxt} per credit hour")
        elif re.fullmatch(r"(MBA\s*/\s*)?MS", line, re.I) and "MS" not in fees:
            fees["MS"] = (amount, f"{nxt} per credit hour")
    return fees


def parse_eligibility(html: str) -> list[tuple[str, str, str]]:
    """[(level, heading, text)] — one entry per numbered section, e.g. '2. BS (Computing Programs)'."""
    lines = text_lines(BeautifulSoup(html, "html.parser"))
    sections: list[tuple[str, str, str]] = []
    heading: str | None = None
    body: list[str] = []

    def close() -> None:
        if heading:
            level = "MS" if re.match(r"^\d+\.\s+(MS|MBA)\b", heading) else "UG"
            sections.append((level, heading, " ".join(body)))

    for line in lines:
        if re.match(r"^\d+\.\s+(BS|BBA|MS|MBA)\b", line):
            close()
            heading, body = line, []
        elif heading and re.match(r"^(Copyright|Contact Us|Graduate|Postgraduate)", line):
            close()
            heading, body = None, []
        elif heading:
            body.append(line)
    close()
    return sections


def eligibility_for(name: str, level: str, sections: list[tuple[str, str, str]]) -> tuple[str | None, str | None]:
    """Pick the section whose heading or body mentions this program. Returns (text, family)."""
    inner = re.search(r"\(([^)]+)\)", name)
    subject = (inner.group(1) if inner else re.sub(r"^(BS|BBA|MS|MBA)\s+", "", name)).strip().lower()
    best = None
    for lvl, heading, text in sections:
        if lvl != level:
            continue
        hay = f"{heading} {text}".lower()
        if subject and subject in hay:
            best = (heading, text)
            if subject in heading.lower():
                break
    if not best:
        return None, None
    heading, text = best
    # Keep the requirements themselves, not the test-weightage table that follows.
    m = re.search(r"\bEligibility\b(.*?)(Selection Criteria|$)", text)
    if m and m.group(1).strip():
        text = m.group(1)
        text = re.sub(r"\s\d\s(?=[A-Z])", "; ", " " + text).strip("; ")
    family = re.sub(r"^\d+\.\s*", "", heading)
    fam = re.search(r"\(([^)]*Programs?)\)", family)
    return truncate(text, 600), (fam.group(1).replace(" Programs", "").replace(" Program", "") if fam else None)


def parse_schedule(html: str) -> dict[str, tuple[date | None, date | None]]:
    """Application window per level from the (last, i.e. current) schedule table."""
    lines = text_lines(BeautifulSoup(html, "html.parser"))
    year = date.today().year
    for line in lines:
        m = re.search(r"Admission Schedule (\d{4})", line)
        if m:
            year = int(m.group(1))
    idx = [i for i, l in enumerate(lines) if l.startswith("Admission Application Submission")]
    if not idx:
        return {}
    i = idx[-1]
    ug = parse_range(lines[i + 1], year) if i + 1 < len(lines) else (None, None)
    ms = parse_range(lines[i + 2], year) if i + 2 < len(lines) else ug
    return {"UG": ug, "MS": ms}


def parse_program(html: str, url: str) -> dict:
    soup = BeautifulSoup(html, "html.parser")
    title = soup.select_one("h2.captions")
    name = clean_space(title.get_text()) if title else None
    curriculum = []
    for td in soup.select("td.text-left"):
        course = clean_space(td.get_text())
        if not course:
            continue
        course = re.sub(r"^[A-Z]{2,3}\s?\d{3,4}\s+", "", course)  # drop course code
        if course not in curriculum:
            curriculum.append(course)
    text = " ".join(text_lines(soup))
    credits = re.search(r"at least (\d{2,3}) credit hours", text)
    return {
        "name": name,
        "curriculum": curriculum[:40],
        "total_credits": int(credits.group(1)) if credits else None,
        "url": url,
    }


def _display_name(full: str | None, url: str) -> str:
    """'Bachelor of Science (Computer Science)' → 'BS Computer Science'."""
    if full:
        m = re.match(r"(Bachelor|Master) of ([A-Za-z ]+?)\s*\((.+)\)$", full)
        if m:
            prefix = {"Bachelor": "BS", "Master": "MS"}[m.group(1)]
            if m.group(2).strip().lower().startswith("business administration"):
                prefix = "BBA" if m.group(1) == "Bachelor" else "MBA"
                return f"{prefix} {m.group(3)}".strip()
            return f"{prefix} {m.group(3)}"
        return full
    code = url.rsplit("/", 1)[-1]
    return code.replace("(", " (")


class FastAdapter(Adapter):
    key = "fast"
    city = "Islamabad"
    name_words = ("computer", "emerging", "sciences")

    def crawl(self, fetcher: Fetcher) -> list[ProgramRecord]:
        links = parse_program_links(fetcher.get(f"{BASE}/Degree-Programs"))
        fees = _safe(lambda: parse_fees(fetcher.get(f"{BASE}/Admissions/FeeStructure")), {})
        sections = _safe(lambda: parse_eligibility(fetcher.get(f"{BASE}/Admissions/EligibilityCriteria")), [])
        schedule = _safe(lambda: parse_schedule(fetcher.get(f"{BASE}/Admissions/Schedule")), {})

        out: list[ProgramRecord] = []
        for url in links:
            try:
                p = parse_program(fetcher.get(url), url)
            except Exception as e:
                log.warning("FAST program page failed %s: %s", url, e)
                continue
            name = _display_name(p["name"], url)
            level = level_of(name) or ("MS" if "/Program/M" in url else "UG")
            semesters = 8 if level == "UG" else 4
            per_sem_credits = (p["total_credits"] / semesters) if p["total_credits"] else None
            rate, rate_text = fees.get(level, (None, None))
            elig, family = eligibility_for(name, level, sections)
            open_, deadline = schedule.get(level, (None, None))
            out.append(ProgramRecord(
                name=name,
                level=level,
                discipline=family,
                duration="4 years" if level == "UG" else "2 years",
                eligibility=elig,
                curriculum=p["curriculum"],
                fee_per_semester_pkr=fee_per_semester(rate, "credit_hour", per_sem_credits, level),
                fee_raw=rate_text,
                admission_open=open_,
                admission_deadline=deadline,
                expected_opening=None if open_ else "Usually opens in May",
                source_url=url,
            ))
        return out


def _safe(fn, default):
    try:
        return fn()
    except Exception as e:
        log.warning("FAST helper page failed: %s", e)
        return default
