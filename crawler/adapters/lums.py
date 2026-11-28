"""LUMS — Lahore University of Management Sciences (HEC city: Lahore).

Pages used:
  /programmes                  → /programmes/<slug> links (undergraduate)
  /programmes/<slug>           → title, graduation credit hours, core course list,
                                 per-credit-hour rate, minimum eligibility, deadline
"""

from __future__ import annotations

import logging
import re
from urllib.parse import urljoin

from bs4 import BeautifulSoup

from fetch import Fetcher, text_lines
from normalize import clean_space, fee_per_semester, level_of, parse_amount, parse_long_date, truncate
from records import ProgramRecord

from .base import Adapter

log = logging.getLogger("crawler.lums")

BASE = "https://www.lums.edu.pk"


def parse_program_links(html: str) -> list[str]:
    soup = BeautifulSoup(html, "html.parser")
    links: list[str] = []
    for a in soup.find_all("a", href=True):
        href = a["href"].split("#")[0].split("?")[0]
        if re.fullmatch(r"(https://www\.lums\.edu\.pk)?/programmes/[a-z0-9-]+", href):
            url = urljoin(BASE, href)
            if url not in links:
                links.append(url)
    return links


def _discipline(name: str) -> str | None:
    n = name.lower()
    for words, label in (
        (("engineering",), "Engineering"),
        (("computer", "data"), "Computing"),
        (("accounting", "management", "finance"), "Business"),
        (("llb", "law"), "Law"),
        (("biology", "chemistry", "physics", "mathematics"), "Sciences"),
        (("economics",), "Economics"),
        (("english", "history", "literature", "political", "psychology", "anthropology"), "Humanities & Social Sciences"),
    ):
        if any(w in n for w in words):
            return label
    return None


def parse_program(html: str, url: str) -> ProgramRecord | None:
    soup = BeautifulSoup(html, "html.parser")
    h1 = soup.find("h1")
    name = clean_space(h1.get_text()) if h1 else None
    if not name:
        return None
    level = level_of(name)
    if level is None:
        return None

    # Core courses: the first <ul> after a paragraph mentioning "core courses".
    curriculum: list[str] = []
    marker = soup.find(string=re.compile(r"core courses", re.I))
    if marker:
        ul = marker.find_next("ul")
        if ul:
            for li in ul.find_all("li"):
                c = clean_space(li.get_text())
                if c and c not in curriculum:
                    curriculum.append(c)

    lines = text_lines(soup)
    text = " ".join(lines)

    credits = None
    for i, line in enumerate(lines):
        if line.startswith("Graduation Requirement") and i + 1 < len(lines):
            m = re.match(r"(\d{2,3})\s+Credit Hours", lines[i + 1])
            if m:
                credits = int(m.group(1))
                break

    rate_m = re.search(r"per credit hour rate[^.]*?is\s+(PKR\s*[\d,]+)", text, re.I)
    rate = parse_amount(rate_m.group(1)) if rate_m else None
    per_sem = credits / 8 if credits else None

    eligibility = _eligibility(lines)

    deadline_m = re.search(r"application submission deadline[^.]*? is ([A-Za-z]+ \d{1,2}, \d{4})", text, re.I)
    deadline = parse_long_date(deadline_m.group(1)) if deadline_m else None

    return ProgramRecord(
        name=name,
        level=level,
        discipline=_discipline(name),
        duration="4 years" if level == "UG" else "2 years",
        eligibility=eligibility,
        curriculum=curriculum[:30],
        fee_per_semester_pkr=fee_per_semester(rate, "credit_hour", per_sem, level),
        fee_raw=f"{rate_m.group(1)} per credit hour" if rate_m else None,
        admission_deadline=deadline,
        expected_opening=None if deadline else "Applications usually open in October",
        source_url=url,
    )


def _eligibility(lines: list[str]) -> str | None:
    """Minimum academic requirement, from 'Successful completion of …' up to the A-Level notes."""
    try:
        start = next(i for i, l in enumerate(lines) if l.startswith("Successful completion of"))
    except StopIteration:
        return None
    chunk: list[str] = []
    for line in lines[start:start + 40]:
        if line.startswith(("The three best subjects", "American High School", "Candidates who")):
            break
        if re.fullmatch(r"\d", line):  # footnote markers
            continue
        chunk.append(line)
    text = re.sub(r"\s+([,;.)])", r"\1", " ".join(chunk)).replace("( ", "(")
    return truncate(text, 600)


class LumsAdapter(Adapter):
    key = "lums"
    city = "Lahore"
    name_words = ("lahore", "management", "sciences")

    def crawl(self, fetcher: Fetcher) -> list[ProgramRecord]:
        out: list[ProgramRecord] = []
        for url in parse_program_links(fetcher.get(f"{BASE}/programmes")):
            try:
                rec = parse_program(fetcher.get(url), url)
                if rec:
                    out.append(rec)
            except Exception as e:
                log.warning("LUMS program page failed %s: %s", url, e)
        return out

    def university_extras(self) -> dict:
        return {
            "scholarships": "Need-based financial aid (loan + waiver) covers tuition and registration fees; "
            "the National Outreach Programme supports talented students from under-served areas; "
            "merit scholarships cover partial to full tuition for top-ranked students.",
        }
