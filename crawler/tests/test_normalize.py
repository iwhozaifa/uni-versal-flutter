from datetime import date

from db import decide
from normalize import (
    fee_per_semester,
    fee_unit,
    level_of,
    parse_amount,
    parse_long_date,
    parse_range,
    program_key,
    strip_city_suffix,
    university_key,
)


def test_city_suffix_only_strips_trailing_city():
    assert strip_city_suffix("TIMES University, Multan") == "TIMES University"
    assert strip_city_suffix("Riphah International University (Islamabad)") == "Riphah International University"
    assert strip_city_suffix("University of Lahore") == "University of Lahore"
    assert strip_city_suffix("Lahore School of Economics") == "Lahore School of Economics"


def test_keys_are_stable_across_punctuation():
    a = university_key("National University of Computer & Emerging Sciences", "Islamabad")
    b = university_key("National University of Computer and Emerging Sciences", "Islamabad")
    assert a == b
    assert program_key(a, "UG", "BS (Computer Science)") == program_key(a, "UG", "BS Computer Science")


def test_level_of():
    assert level_of("BS Computer Science") == "UG"
    assert level_of("BBA (Hons)") == "UG"
    assert level_of("MS Data Science") == "MS"
    assert level_of("M.Phil. Economics") == "MS"
    assert level_of("MBA") == "MS"
    assert level_of("PhD Economics") is None
    assert level_of("Ph.D. Program") is None


def test_amounts_and_units():
    assert parse_amount("Rs. 12,000") == 12000
    assert parse_amount("PKR 45,800/-") == 45800
    assert parse_amount("no money here") is None
    assert fee_unit("Rs 9,500 per credit hour") == "credit_hour"
    assert fee_unit("Rs 300,000 per annum") == "year"
    assert fee_unit("Rs 150,000") == "semester"


def test_fee_normalisation():
    assert fee_per_semester(12000, "credit_hour", 134 / 8) == 201000
    assert fee_per_semester(10000, "credit_hour") == 180000  # default 18 cr/sem for UG
    assert fee_per_semester(10000, "credit_hour", level="MS") == 90000
    assert fee_per_semester(300000, "year") == 150000
    assert fee_per_semester(150000, "semester") == 150000
    assert fee_per_semester(0, "semester") is None


def test_dates():
    assert parse_range("May 20 (Wed) - Jun 30 (Tue)", 2026) == (date(2026, 5, 20), date(2026, 6, 30))
    assert parse_range("Nov 15 - Jan 10", 2026) == (date(2026, 11, 15), date(2027, 1, 10))
    assert parse_long_date("deadline is January 27, 2027; 5:00 pm") == date(2027, 1, 27)


def test_upsert_rules_respect_admin():
    assert decide(None) == "insert"
    assert decide({"id": 1, "locked": False, "deleted_at": None}) == "update"
    assert decide({"id": 1, "locked": True, "deleted_at": None}) == "skip"
    assert decide({"id": 1, "locked": False, "deleted_at": "2026-11-01"}) == "skip"
