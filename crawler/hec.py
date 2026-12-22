"""The roster: HEC's list of recognised universities, filtered to our three cities."""

from __future__ import annotations

import logging
import re
from urllib.parse import urljoin

from bs4 import BeautifulSoup

from fetch import Fetcher
from normalize import clean_space, strip_city_suffix
from records import CITIES, UniversityRecord

log = logging.getLogger("crawler.hec")

HEC_LIST_URL = "https://www.hec.gov.pk/english/universities/pages/recognised.aspx"


def extra_campuses() -> list[UniversityRecord]:
    """Recognised sub-campuses the HEC list files under the main campus's city."""
    return [
        UniversityRecord(name="Air University Multan Campus", city="Multan", sector="Public",
                         website="https://aumc.edu.pk", address="Bahawalpur Road, Multan"),
    ]


def parse_list(html: str, cities: tuple[str, ...] = CITIES) -> list[UniversityRecord]:
    """Parse the HEC list page. Each university is an <li data-position=...> card
    whose inner <li> carries City / Sector attributes and a 'read more' link."""
    soup = BeautifulSoup(html, "html.parser")
    wanted = {c.lower(): c for c in cities}
    out: list[UniversityRecord] = []
    seen: set[str] = set()
    for card in soup.select("li[data-position]"):
        attrs = card.find(attrs={"city": True})
        if attrs is None:
            continue
        city = wanted.get((attrs.get("city") or "").strip().lower())
        if city is None:
            continue
        name = strip_city_suffix(clean_space(card.get("data-position")) or "")
        if not name or (name, city) in seen:
            continue
        seen.add((name, city))
        link = card.select_one("a.read-more-arrow") or card.find("a", href=True)
        detail = urljoin(HEC_LIST_URL, re.sub(r"(?<!:)//+", "/", link["href"])) if link else None
        sector = (attrs.get("sector") or "").strip().title() or None
        out.append(UniversityRecord(
            name=name,
            city=city,
            sector=sector if sector in ("Public", "Private") else None,
            hec_id=_slug(detail),
            source_url=detail,
        ))
    return out


def parse_detail(html: str) -> dict:
    """Website and first address line from a HEC university page."""
    soup = BeautifulSoup(html, "html.parser")
    result: dict = {}
    site = soup.select_one('[data-name="Page Field: University Website"] a[href]')
    if site:
        result["website"] = site["href"].strip()
    contact = soup.select_one('[data-name="Page Field: Contact Information"]')
    if contact:
        for raw in contact.get_text("\n").split("\n"):
            address = clean_space(raw)
            if not address:
                continue
            # Skip phone-only lines, labels ("Focal Person :") and emails.
            if re.fullmatch(r"[\d\s+()\-/,.]+", address) or address.endswith(":") or "@" in address:
                continue
            if re.match(r"(?i)(focal person|phone|tel|fax|email|uan)\b", address):
                continue
            result["address"] = address
            break
    return result


def _slug(url: str | None) -> str | None:
    if not url:
        return None
    m = re.search(r"/Pages/[^/]+/([^/]+)\.aspx", url, re.I)
    return m.group(1) if m else None


def find_og_image(html: str, base: str) -> str | None:
    """og:image or an obvious logo from a university homepage."""
    soup = BeautifulSoup(html, "html.parser")
    og = soup.find("meta", attrs={"property": "og:image"}) or soup.find("meta", attrs={"name": "og:image"})
    if og and og.get("content"):
        return urljoin(base, og["content"].strip())
    logo = soup.find("img", attrs={"src": re.compile(r"logo", re.I)})
    if logo:
        return urljoin(base, logo["src"].strip())
    return None


def crawl(fetcher: Fetcher, cities: tuple[str, ...] = CITIES, with_details: bool = True,
          with_images: bool = True) -> list[UniversityRecord]:
    unis = parse_list(fetcher.get(HEC_LIST_URL), cities) + [u for u in extra_campuses() if u.city in cities]
    log.info("HEC roster: %d universities in %s", len(unis), ", ".join(cities))
    if not with_details:
        return unis
    # Homepages are only for a logo: give up fast on dead sites (a 25s x 3-try fetch took ~85s each).
    quick = Fetcher(timeout=8, retries=0)
    for i, u in enumerate(unis, 1):
        log.info("[%d/%d] %s", i, len(unis), u.name)
        if u.source_url:
            try:
                d = parse_detail(fetcher.get(u.source_url))
                u.website = d.get("website")
                u.address = d.get("address")
            except Exception as e:  # one bad page shouldn't stop the roster
                log.warning("HEC detail failed for %s: %s", u.name, e)
        if with_images and u.website:
            try:
                u.image_url = find_og_image(quick.get(u.website), u.website)
            except Exception as e:
                log.debug("No image for %s: %s", u.name, e)
    return unis
