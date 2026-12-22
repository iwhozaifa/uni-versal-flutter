"""Parsers against small fixtures that mirror each site's real markup."""

from datetime import date

import hec
from adapters import aumc, bzu, fast, lums
from adapters.base import Adapter
from records import UniversityRecord

HEC_LIST = """
<ul>
 <li data-position='COMSATS University, Islamabad' class='card'>
   <div class='desc'>COMSATS University, Islamabad</div>
   <ul class='card-actions'><li City='Islamabad' Sector='Public' Province='Islamabad Capital Territory'>ICT</li></ul>
   <a class='read-more-arrow' href='https://www.hec.gov.pk//english/universities/Pages/Islamabad/COMSATS.aspx'></a>
 </li>
 <li data-position='University of Lahore' class='card'>
   <ul><li City='Lahore' Sector='Private'>Punjab</li></ul>
   <a class='read-more-arrow' href='/english/universities/Pages/Punjab/University-of-Lahore.aspx'></a>
 </li>
 <li data-position='Aga Khan University' class='card'>
   <ul><li City='Karachi' Sector='Private'>Sindh</li></ul>
 </li>
</ul>
"""

HEC_DETAIL = """
<div data-name="Page Field: University Website"><a href="http://www.bzu.edu.pk/">http://www.bzu.edu.pk/</a></div>
<div data-name="Page Field: Contact Information">Focal Person :<br/>Bosan Road, Multan <br />+92-61-9210069</div>
"""


def test_hec_list_filters_cities_and_cleans_names():
    unis = hec.parse_list(HEC_LIST)
    assert [(u.name, u.city, u.sector) for u in unis] == [
        ("COMSATS University", "Islamabad", "Public"),
        ("University of Lahore", "Lahore", "Private"),
    ]
    assert unis[0].hec_id == "COMSATS"
    assert unis[0].source_url == "https://www.hec.gov.pk/english/universities/Pages/Islamabad/COMSATS.aspx"
    assert unis[1].source_url.startswith("https://www.hec.gov.pk/english/")


def test_hec_detail_skips_labels_and_phones():
    assert hec.parse_detail(HEC_DETAIL) == {"website": "http://www.bzu.edu.pk/", "address": "Bosan Road, Multan"}


def test_og_image():
    html = '<meta property="og:image" content="/img/cover.jpg">'
    assert hec.find_og_image(html, "https://x.edu.pk/") == "https://x.edu.pk/img/cover.jpg"


BZU_PAGE = """
<article class="pp-card">
  <a class="pp-dept">School of Economics</a>
  <h3 class="pp-name">BS Economics (Morning/Evening Programs) Semester System</h3>
  <div class="pp-req"><h4>Admission requirements</h4><div class="pp-rich"><p>Intermediate with 2nd division.</p></div></div>
</article>
<article class="pp-card">
  <a class="pp-dept">Department of History and Civilization Studies</a>
  <h3 class="pp-name">M.Phil. Program Semester System</h3>
  <div class="pp-req"><div class="pp-rich"><p>N/A</p></div></div>
</article>
<article class="pp-card"><h3 class="pp-name">PhD Economics</h3></article>
<article class="pp-card"><a class="pp-dept">Department of Civil Engineering</a><h3 class="pp-name"> </h3></article>
"""


AUMC_FEE = """
<table><tr><th>Programs</th><th>Fee / Cr.Hr (Rs.)</th><th>Credit Hours</th><th>1st Sem Fee</th></tr>
<tr><td colspan="4">Undergraduate Programs (BS)</td></tr>
<tr><td>BS Computer Science</td><td>9,150</td><td>16</td><td>146,400</td></tr>
<tr><td>MS Mathematics</td><td>9,000</td><td>11</td><td>99,000</td></tr>
<tr><td>PhD Mathematics</td><td>7,000</td><td>10</td><td>70,000</td></tr></table>
<!-- <table><tr><td>BS Old</td><td>1</td><td>1</td><td>1</td></tr></table> -->
"""


def test_aumc_fee_tables():
    progs = aumc.parse_fee_tables(AUMC_FEE)
    assert [(p.name, p.level, p.fee_per_semester_pkr) for p in progs] == [
        ("BS Computer Science", "UG", 146400), ("MS Mathematics", "MS", 99000)]  # PhD and commented-out rows skipped
    assert progs[0].fee_raw == "Rs 9,150 per credit hour, 16 credit hours in the first semester"


def test_bzu_cards():
    ug = bzu.parse_cards(BZU_PAGE, "UG")
    assert [p.name for p in ug] == ["BS Economics", "M.Phil History and Civilization Studies"]
    assert ug[0].level == "UG" and ug[0].discipline == "School of Economics"
    assert ug[0].eligibility == "Intermediate with 2nd division."
    assert ug[1].level == "MS" and ug[1].eligibility is None  # "N/A" dropped, PhD skipped


FAST_FEES = "<table><tr><td>Program</td><td>Fee</td></tr><tr><td>BBA / BS</td><td>Rs. 12,000</td></tr><tr><td>MBA / MS</td><td>Rs. 13,500</td></tr></table>"
FAST_SCHEDULE = """
<p>Tentative Admission Schedule 2026</p><!-- old -->
<p>Admission Application Submission</p><p>May 20 (Wed) - Jun 26 (Fri)</p><p>May 20 (Wed) - Jun 26 (Fri)</p>
<p>Tentative Admission Schedule 2026</p>
<p>Admission Application Submission</p><p>May 20 (Wed) - Jun 30 (Tue)</p><p>Jun 1 (Mon) - Jul 15 (Wed)</p>
"""
FAST_ELIG = """
<p>2. BS (Computing Programs)</p><p>Bachelor of Science (Computer Science)</p>
<p>Eligibility</p><p>1</p><p>SSC (Matric) 60% minimum marks</p><p>2</p><p>HSSC (FSc) 50% minimum marks</p>
<p>Selection Criteria</p><p>Test 50%</p>
<p>Graduate Programs</p>
<p>3. MS (Artificial Intelligence / Computer Science)</p><p>Eligibility</p><p>16 years of education</p>
"""
FAST_PROGRAM = """
<h2 class="captions">Bachelor of Science (Computer Science)</h2>
<p>Passed courses totaling at least 134 credit hours, including all core courses.</p>
<table><tr><td class="text-left">CS1002 Programming Fundamentals</td></tr>
<tr><td class="text-left">CS2001 Data Structures</td></tr></table>
"""


def test_fast_pages():
    assert fast.parse_fees(FAST_FEES) == {
        "UG": (12000, "Rs. 12,000 per credit hour"),
        "MS": (13500, "Rs. 13,500 per credit hour"),
    }
    sched = fast.parse_schedule(FAST_SCHEDULE)
    assert sched["UG"] == (date(2026, 5, 20), date(2026, 6, 30))  # the current (last) table
    assert sched["MS"] == (date(2026, 6, 1), date(2026, 7, 15))

    sections = fast.parse_eligibility(FAST_ELIG)
    assert [(lvl, h) for lvl, h, _ in sections] == [
        ("UG", "2. BS (Computing Programs)"),
        ("MS", "3. MS (Artificial Intelligence / Computer Science)"),
    ]
    text, family = fast.eligibility_for("BS Computer Science", "UG", sections)
    assert "60%" in text and "Selection" not in text
    assert family == "Computing"

    p = fast.parse_program(FAST_PROGRAM, "https://www.nu.edu.pk/Program/BS(CS)")
    assert fast._display_name(p["name"], "") == "BS Computer Science"
    assert p["total_credits"] == 134
    assert p["curriculum"] == ["Programming Fundamentals", "Data Structures"]


LUMS_PROGRAM = """
<h1><span>BS Computer Science</span></h1>
<p>Graduation Requirement</p><p>130 Credit Hours</p>
<p>Computer Science majors must take the following Computer Science core courses for a total of 42 credits:</p>
<ul><li>Introduction to Programming</li><li>Data Structures</li></ul>
<p>Successful completion of</p><p>Matric</p><p>with</p><p>75% marks or above</p><p>1</p>
<p>The three best subjects cannot include ...</p>
<p>The per credit hour rate for FY 2026–27 is PKR 45,800/-</p>
<p>The application submission deadline for all UG applicants for the admission of Fall 2027 is January 27, 2027; 5:00 pm.</p>
"""


def test_lums_program():
    p = lums.parse_program(LUMS_PROGRAM, "https://www.lums.edu.pk/programmes/bs-computer-science")
    assert p.name == "BS Computer Science" and p.level == "UG"
    assert p.curriculum == ["Introduction to Programming", "Data Structures"]
    assert p.fee_per_semester_pkr == 744200  # 45,800 × 130/8
    assert p.eligibility == "Successful completion of Matric with 75% marks or above"
    assert p.admission_deadline == date(2027, 1, 27)
    assert p.discipline == "Computing"


def test_adapter_matching():
    class Dummy(Adapter):
        key, city, name_words = "x", "Islamabad", ("computer", "emerging")

        def crawl(self, fetcher):
            return []

    assert Dummy().matches(UniversityRecord("National University of Computer & Emerging Sciences", "Islamabad"))
    assert not Dummy().matches(UniversityRecord("National University of Computer & Emerging Sciences", "Lahore"))
