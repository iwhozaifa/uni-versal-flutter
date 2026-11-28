"""Writes crawled records to Supabase while respecting admin decisions.

Rules (see README):
  * new record                  → insert as status='pending' (hidden from students)
  * existing, deleted_at set    → skip (admin removed it; never re-add)
  * existing, locked=true       → skip (admin edited it; never overwrite)
  * existing, otherwise         → refresh crawled fields, keep its current status
"""

from __future__ import annotations

import logging
import os
from dataclasses import dataclass
from datetime import datetime, timezone

from normalize import program_key, university_key
from records import ProgramRecord, UniversityRecord

log = logging.getLogger("crawler.db")


def decide(existing: dict | None) -> str:
    """Pure upsert rule — unit tested. Returns "insert", "update" or "skip"."""
    if existing is None:
        return "insert"
    if existing.get("deleted_at") or existing.get("locked"):  # removed or edited by an admin
        return "skip"
    return "update"


@dataclass
class Stats:
    inserted: int = 0
    updated: int = 0
    skipped: int = 0
    failed: int = 0

    def count(self, d: str) -> None:
        if d == "insert":
            self.inserted += 1
        elif d == "update":
            self.updated += 1
        else:
            self.skipped += 1

    def __str__(self) -> str:
        return f"{self.inserted} new, {self.updated} refreshed, {self.skipped} skipped, {self.failed} failed"


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


class Store:
    """Supabase writer. Uses the service-role key, which bypasses RLS."""

    def __init__(self, url: str | None = None, key: str | None = None):
        from supabase import create_client  # imported lazily so --dry-run needs no keys

        url = url or os.environ["SUPABASE_URL"]
        key = key or os.environ["SUPABASE_SERVICE_ROLE_KEY"]
        self.client = create_client(url, key)

    def _existing(self, table: str, crawl_key: str) -> dict | None:
        res = (self.client.table(table)
               .select("id, locked, deleted_at")
               .eq("crawl_key", crawl_key)
               .limit(1)
               .execute())
        return res.data[0] if res.data else None

    def upsert_university(self, u: UniversityRecord, stats: Stats) -> str | None:
        """Returns the row id the programs should attach to (None if skipped as removed)."""
        key = university_key(u.name, u.city)
        existing = self._existing("universities", key)
        d = decide(existing)
        stats.count(d)
        row = {**u.row(), "crawl_key": key, "last_crawled_at": _now()}
        if d == "insert":
            row["status"] = "pending"
            res = self.client.table("universities").insert(row).execute()
            return res.data[0]["id"]
        if d == "update":
            self.client.table("universities").update(row).eq("id", existing["id"]).execute()
            return existing["id"]
        # Locked universities still get their programs refreshed; removed ones don't.
        return None if existing.get("deleted_at") else existing["id"]

    def upsert_program(self, uni_id: str, uni_key: str, p: ProgramRecord, stats: Stats) -> None:
        key = program_key(uni_key, p.level, p.name)
        existing = self._existing("programs", key)
        d = decide(existing)
        stats.count(d)
        row = {**p.row(), "university_id": uni_id, "crawl_key": key, "last_crawled_at": _now()}
        if d == "insert":
            row["status"] = "pending"
            self.client.table("programs").insert(row).execute()
        elif d == "update":
            self.client.table("programs").update(row).eq("id", existing["id"]).execute()
