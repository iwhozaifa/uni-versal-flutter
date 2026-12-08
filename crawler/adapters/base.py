"""Adapter contract: one class per university website we know how to read."""

from __future__ import annotations

from abc import ABC, abstractmethod

from fetch import Fetcher
from normalize import norm_name
from records import ProgramRecord, UniversityRecord


class Adapter(ABC):
    #: Short id used on the command line (--only fast).
    key: str
    #: City the HEC roster lists this university under.
    city: str
    #: Normalised words that must all appear in the HEC name to match.
    name_words: tuple[str, ...]

    def matches(self, uni: UniversityRecord) -> bool:
        if uni.city != self.city:
            return False
        n = norm_name(uni.name)
        return all(w in n.split() or w in n for w in self.name_words)

    @abstractmethod
    def crawl(self, fetcher: Fetcher) -> list[ProgramRecord]:
        """Fetch and parse every UG/MS program. Must not raise for a single bad page."""

    def university_extras(self) -> dict:
        """Optional university-level fields (e.g. scholarships) learnt while crawling."""
        return {}
