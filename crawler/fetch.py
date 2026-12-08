"""Polite HTTP session shared by every crawler step."""

from __future__ import annotations

import logging
import time

import requests
from bs4 import BeautifulSoup

log = logging.getLogger("crawler")

USER_AGENT = "UniversalCrawler/1.0 (student project; HEC university finder)"


class Fetcher:
    def __init__(self, delay: float = 0.6, timeout: float = 25, retries: int = 2):
        self.session = requests.Session()
        self.session.headers.update({"User-Agent": USER_AGENT, "Accept-Language": "en"})
        self.delay = delay
        self.timeout = timeout
        self.retries = retries
        self._last = 0.0

    def get(self, url: str) -> str:
        """GET with a small delay between requests and a couple of retries."""
        last_error: Exception | None = None
        for attempt in range(self.retries + 1):
            wait = self.delay - (time.monotonic() - self._last)
            if wait > 0:
                time.sleep(wait)
            try:
                self._last = time.monotonic()
                r = self.session.get(url, timeout=self.timeout)
                r.raise_for_status()
                r.encoding = r.encoding or "utf-8"
                return r.text
            except requests.RequestException as e:
                last_error = e
                log.debug("GET %s failed (attempt %d): %s", url, attempt + 1, e)
                time.sleep(1.5 * (attempt + 1))
        raise last_error  # type: ignore[misc]

    def soup(self, url: str) -> BeautifulSoup:
        return BeautifulSoup(self.get(url), "html.parser")


def text_lines(soup: BeautifulSoup) -> list[str]:
    """Visible text split into non-empty, whitespace-collapsed lines."""
    for tag in soup(["script", "style", "noscript"]):
        tag.decompose()
    lines = []
    for raw in soup.get_text("\n").split("\n"):
        line = " ".join(raw.replace("\xa0", " ").split())
        if line:
            lines.append(line)
    return lines
