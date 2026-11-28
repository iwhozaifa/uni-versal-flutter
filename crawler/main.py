"""Uni-versal crawler — run twice a month by GitHub Actions.

  python main.py --dry-run            # crawl and print, write nothing
  python main.py                      # crawl and write to Supabase (needs env keys)
  python main.py --only bzu --dry-run # one adapter, quick check

Env (for writing): SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
"""

from __future__ import annotations

import argparse
import json
import logging
import sys

import hec
from adapters import ADAPTERS
from fetch import Fetcher
from normalize import university_key
from records import CITIES, ProgramRecord, UniversityRecord

log = logging.getLogger("crawler")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true", help="print results, don't write to Supabase")
    ap.add_argument("--only", choices=[a.key for a in ADAPTERS], help="run a single adapter")
    ap.add_argument("--cities", nargs="+", choices=CITIES, default=list(CITIES))
    ap.add_argument("--no-details", action="store_true", help="skip HEC detail pages (website/address)")
    ap.add_argument("--no-images", action="store_true", help="skip homepage og:image lookup")
    ap.add_argument("--json", metavar="FILE", help="also save everything crawled to a JSON file")
    ap.add_argument("-v", "--verbose", action="store_true")
    args = ap.parse_args(argv)

    logging.basicConfig(level=logging.DEBUG if args.verbose else logging.INFO,
                        format="%(asctime)s %(levelname)-7s %(name)s: %(message)s", datefmt="%H:%M:%S")

    fetcher = Fetcher()
    cities = tuple(args.cities)

    # 1. Roster from HEC. If this fails there's nothing sensible to do.
    try:
        quick = args.only is not None
        unis = hec.crawl(fetcher, cities,
                         with_details=not (args.no_details or quick),
                         with_images=not (args.no_images or args.no_details or quick))
    except Exception as e:
        log.error("HEC roster failed: %s", e)
        return 2

    # 2. Program details from adapters. Each adapter fails on its own.
    adapters = [a for a in ADAPTERS if (args.only is None or a.key == args.only) and a.city in cities]
    programs: dict[str, list[ProgramRecord]] = {}
    summary: list[str] = []
    for adapter in adapters:
        uni = next((u for u in unis if adapter.matches(u)), None)
        if uni is None:
            summary.append(f"{adapter.key}: no matching university in HEC roster")
            continue
        try:
            found = adapter.crawl(fetcher)
            programs[university_key(uni.name, uni.city)] = found
            for k, v in adapter.university_extras().items():
                setattr(uni, k, v)
            summary.append(f"{adapter.key}: {len(found)} programs for {uni.name}")
        except Exception as e:
            log.exception("adapter %s failed", adapter.key)
            summary.append(f"{adapter.key}: FAILED ({e})")

    if args.only:
        unis = [u for u in unis if university_key(u.name, u.city) in programs]

    if args.json:
        _save_json(args.json, unis, programs)

    if args.dry_run:
        _print(unis, programs)
    else:
        from db import Stats, Store

        store = Store()
        uni_stats, prog_stats = Stats(), Stats()
        for u in unis:
            key = university_key(u.name, u.city)
            try:
                uni_id = store.upsert_university(u, uni_stats)
            except Exception as e:
                uni_stats.failed += 1
                log.warning("write failed for %s: %s", u.name, e)
                continue
            if uni_id is None:
                continue
            for p in programs.get(key, []):
                try:
                    store.upsert_program(uni_id, key, p, prog_stats)
                except Exception as e:
                    prog_stats.failed += 1
                    log.warning("write failed for %s / %s: %s", u.name, p.name, e)
        summary.append(f"universities: {uni_stats}")
        summary.append(f"programs: {prog_stats}")

    log.info("── summary ──")
    log.info("roster: %d universities", len(unis))
    for line in summary:
        log.info(line)
    return 0


def _print(unis: list[UniversityRecord], programs: dict[str, list[ProgramRecord]]) -> None:
    for u in unis:
        progs = programs.get(university_key(u.name, u.city), [])
        print(f"\n{u.city:<10} {u.name}  [{u.sector or '?'}]  {u.website or ''}")
        if u.address:
            print(f"{'':<10} {u.address}")
        for p in progs[:8]:
            fee = f"Rs {p.fee_per_semester_pkr:,}/sem" if p.fee_per_semester_pkr else "fee —"
            print(f"{'':<12}{p.level:<3} {p.name[:60]:<60} {fee}  {len(p.curriculum)} courses")
        if len(progs) > 8:
            print(f"{'':<12}… and {len(progs) - 8} more")


def _save_json(path: str, unis: list[UniversityRecord], programs: dict[str, list[ProgramRecord]]) -> None:
    data = [{**u.row(), "programs": [p.row() for p in programs.get(university_key(u.name, u.city), [])]}
            for u in unis]
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    log.info("saved %s", path)


if __name__ == "__main__":
    sys.exit(main())
