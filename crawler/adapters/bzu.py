"""BZU — Bahauddin Zakariya University (HEC city: Multan).

Pages used:
  /programs.php?ptype=1&page=N   → undergraduate program cards
  /programs.php?ptype=2&page=N   → graduate (MS/MPhil) program cards
Each card (2026 redesign): .pp-name (name), .pp-dept (department), .pp-req .pp-rich (requirements).
BZU doesn't publish per-program fees on these pages, so fee is left for the admin.
"""

from __future__ import annotations

import logging
import re

from bs4 import BeautifulSoup

from fetch import Fetcher
from normalize import clean_space, level_of, norm_name, truncate
from records import ProgramRecord

from .base import Adapter

log = logging.getLogger("crawler.bzu")

BASE = "https://www.bzu.edu.pk"
MAX_PAGES = 15


def clean_program_name(name: str) -> str:
    """'BS Economics (Morning/Evening Programs) Semester System' → 'BS Economics'."""
    n = re.sub(r"\((?:[^)]*(?:morning|evening|weekend|program)[^)]*)\)", "", name, flags=re.I)
    n = re.sub(r"\bsemester system\b", "", n, flags=re.I)
    return clean_space(n.strip(" -,")) or name


def parse_cards(html: str, page_level: str) -> list[ProgramRecord]:
    soup = BeautifulSoup(html, "html.parser")
    out: list[ProgramRecord] = []
    for card in soup.select(".pp-card"):
        title = card.select_one(".pp-name")
        if not title:
            continue
        raw = clean_space(title.get_text()) or ""
        if not raw:  # BZU publishes some cards with a blank title
            continue
        level = level_of(raw)
        if level is None:
            continue
        if page_level == "MS" and level == "UG":
            level = "MS"  # e.g. "M.Phil. Program" on the graduate page
        dept = card.select_one(".pp-dept")
        req = card.select_one(".pp-req .pp-rich")
        elig = clean_space(req.get_text()) if req else None
        if elig and elig.upper() in ("N/A", "NA", "-"):
            elig = None
        name = clean_program_name(raw)
        dept_name = clean_space(dept.get_text()) if dept else None
        # "M.Phil. Program" / "Ph.D." style names carry no subject: borrow it from the department.
        if dept_name and re.fullmatch(r"(BS|B\.?S\.?|M\.?\s?Phil\.?|MS|M\.S\.?)(\s+Program(me)?)?", name, re.I):
            subject = re.sub(r"^(Department|Institute|School|Centre|Center) of\s+", "", dept_name, flags=re.I)
            name = f"{name.split()[0].rstrip('.')} {subject}"
        out.append(ProgramRecord(
            name=name,
            level=level,
            discipline=dept_name,
            duration="4 years" if level == "UG" else "2 years",
            eligibility=truncate(elig, 600),
            expected_opening="Usually advertised in July–August",
        ))
    return out


class BzuAdapter(Adapter):
    key = "bzu"
    city = "Multan"
    name_words = ("bahauddin", "zakariya")

    def crawl(self, fetcher: Fetcher) -> list[ProgramRecord]:
        seen: set[tuple[str, str]] = set()
        out: list[ProgramRecord] = []
        for ptype, level in (("1", "UG"), ("2", "MS")):
            for page in range(1, MAX_PAGES + 1):  # pages are numbered from 1
                url = f"{BASE}/programs.php?ptype={ptype}&page={page}"
                try:
                    cards = parse_cards(fetcher.get(url), level)
                except Exception as e:
                    log.warning("BZU page failed %s: %s", url, e)
                    break
                if not cards:
                    break
                fresh = 0
                for c in cards:
                    k = (c.level, norm_name(c.name))
                    if k in seen:
                        continue
                    seen.add(k)
                    c.source_url = url
                    out.append(c)
                    fresh += 1
                if fresh == 0:  # site ignored the page parameter
                    break
        return out
