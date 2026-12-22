"""AUMC — Air University Multan Campus (not in the HEC roster; added via hec.EXTRA_CAMPUSES).

Page used:
  /fee → live tables of programs with fee per credit hour, first-semester credits and first-semester fee.
         (The page also carries an older fee table inside an HTML comment; BeautifulSoup skips it.)
The site has no per-program eligibility in a parseable form, so eligibility is left for the admin.
"""

from __future__ import annotations

from bs4 import BeautifulSoup

from fetch import Fetcher
from normalize import clean_space, level_of, parse_amount
from records import ProgramRecord

from .base import Adapter

BASE = "https://aumc.edu.pk"


def parse_fee_tables(html: str) -> list[ProgramRecord]:
    """Rows of [program, fee per credit hour, credit hours, first-semester fee]; PhD rows are skipped."""
    out: list[ProgramRecord] = []
    for row in BeautifulSoup(html, "html.parser").select("table tr"):
        cells = [clean_space(c.get_text(" ")) or "" for c in row.find_all("td")]
        if len(cells) != 4 or level_of(cells[0]) is None or parse_amount(cells[3]) is None:
            continue
        out.append(ProgramRecord(
            name=cells[0],
            level=level_of(cells[0]),
            fee_per_semester_pkr=parse_amount(cells[3]),
            fee_raw=f"Rs {cells[1]} per credit hour, {cells[2]} credit hours in the first semester",
            source_url=f"{BASE}/fee",
        ))
    return out


class AumcAdapter(Adapter):
    key = "aumc"
    city = "Multan"
    name_words = ("air", "multan")

    def crawl(self, fetcher: Fetcher) -> list[ProgramRecord]:
        return parse_fee_tables(fetcher.get(f"{BASE}/fee"))
