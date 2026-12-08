# Uni-versal

Find HEC-recognised universities and programs in Islamabad, Lahore and Multan.
An Android app (Flutter + Supabase) with a scheduled Python crawler.

CS 281 Mobile Application Development, BSSE F24, Air University.

---

## What's in the repo

| Path | What it is |
|---|---|
| `lib/` | The Flutter app |
| `supabase/schema.sql` | Tables, row-level security, views. Run once in Supabase |
| `crawler/` | Python crawler (HEC roster + per-university adapters) |
| `.github/workflows/crawl.yml` | Runs the crawler on the 1st and 15th of each month |
| `test/` | Flutter unit, SQLite and widget tests |

### Modules: one per student

The project is one Flutter app and one repository. The code is split into three modules, one per team member. Each module has its own folder, and shared code is kept outside the modules.

| # | Student | Module | Where it lives |
|---|---|---|---|
| 1 | Ammar Iqbal (243747) | **Authentication, Navigation & Admin**: Supabase email/password sign-up and login, Student/Admin roles, Scaffold with Drawer and Bottom Navigation Bar, named routes with route guards, admin review/edit/remove of crawled records (validated form with DatePicker; SnackBar and AlertDialog feedback) | `lib/modules/auth_admin/` |
| 2 | Ali Huzaifa (243728) | **Data Collection & Backend**: the crawler (HEC roster and official university websites), cleaning, storage in Supabase, a twice-monthly schedule on GitHub Actions, and the Flutter data layer that reads the data | `crawler/`, `supabase/`, `.github/workflows/`, `lib/modules/data_backend/` |
| 3 | Emaan Safdar (243763) | **Browsing, Search & Local Storage**: city selection, university list, program list and detail (criteria, curriculum, fee, admission dates), search and filters, Google Maps link, offline SQLite saved list | `lib/modules/browsing/` |

```
lib/
  main.dart                    Supabase init (keys from --dart-define-from-file)
  app.dart                     Shared: root state (setState) + AppScope InheritedWidget
  core/                        Shared: design tokens, themes, city palette, formatters,
                               editorial widgets, empty states, top bar

  modules/auth_admin/          ── Student 1: Ammar Iqbal ──
    auth/                      Login, sign-up, AuthService, Profile/roles
    shell/                     HomeShell: Scaffold, Drawer, Bottom Navigation Bar
    routes/                    Named routes, route guards, onGenerateRoute
    profile/                   "You" tab (theme, refresh role, sign out)
    admin/                     Dashboard, review queue, records, edit forms, validators

  modules/data_backend/        ── Student 2: Ali Huzaifa ──
    supabase_repo.dart         Reads approved data; admin approve/edit/remove calls
    models/                    University, Program

  modules/browsing/            ── Student 3: Emaan Safdar ──
    explore/                   City selection, university list
    university/ program/       University detail with program list; program detail
    search/                    Search screen and filter sheet
    saved/                     SQLite SavedRepo and the offline Saved screen
    compare/                   Side-by-side compare (up to 3)
    widgets/                   University card, program row, cover, save button
    links.dart                 Google Maps and website links
```

Modules talk to each other only through `app.dart` (AppScope), the named routes in `auth_admin/routes`, and the models in `data_backend/models`.

State management uses `setState` only. App-wide state (session, role, theme, compare list, saved ids) lives in the root `UniversalAppState`. Screens read it through `AppScope.of(context)`, an `InheritedWidget` that is built into Flutter.

---

## 1. Set up Supabase

1. Open your Supabase project, go to **SQL Editor**, paste all of `supabase/schema.sql`, and click **Run**.
2. In **Authentication → Providers**, make sure **Email** is enabled. For quick demos you can turn off "Confirm email".
3. Copy the keys from **Project Settings → API**:
   - Project URL and **anon / publishable** key: these go into the app.
   - **service_role** key: this goes to the crawler only. Never put it in the app.

### Make someone an admin

Everyone signs up as a student. To promote an account, run this in the SQL Editor:

```sql
update public.profiles set role = 'admin'
where id = (select id from auth.users where email = 'admin@example.com');
```

Then, in the app, open **You → Refresh my role** (or sign out and back in).

## 2. Run the app (Android)

```bash
cp env.example.json env.json        # then fill in SUPABASE_URL and SUPABASE_ANON_KEY
flutter pub get
flutter run --dart-define-from-file=env.json
```

`env.json` is git-ignored. Without keys, the app opens a "Setup needed" screen instead of crashing.

To build an APK: `flutter build apk --dart-define-from-file=env.json`

## 3. Run the crawler

```bash
cd crawler
python -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt

python main.py --dry-run                  # crawl and print, write nothing
python main.py --only bzu --dry-run       # one adapter, quick
SUPABASE_URL=... SUPABASE_SERVICE_ROLE_KEY=... python main.py   # write to Supabase
python -m pytest -q tests                 # parser tests (offline)
```

**What it collects**

- **Roster:** every HEC-recognised university in the three cities, about 81 in total. For each one it records the name, sector, website, address, and a cover image (`og:image`) from the university homepage.
- **Programs**, via the dedicated adapters:

  | Adapter | City | Source | Gets |
  |---|---|---|---|
  | `fast` | Islamabad | nu.edu.pk | ~30 BS/MS programs: curriculum, fee/credit hour, eligibility, admission window |
  | `lums` | Lahore | lums.edu.pk | ~22 UG programmes: core courses, fee/credit hour, eligibility, deadline |
  | `bzu` | Multan | bzu.edu.pk | ~180 BS/MPhil programs: department, eligibility (no fees published) |

  Universities without an adapter appear with their HEC details, and their pages say "Programs coming soon". Admins can fill in or correct details from the app.

**Fees** are normalised to an estimated amount in PKR per semester. A per-credit-hour fee is multiplied by the credit load (the program's total credit hours ÷ semesters, or 18 for UG / 9 for MS when the total isn't published). A yearly fee is halved. The original wording is kept in `fee_raw` and shown in the app.

**How crawled data and admin work interact**

- A new record is inserted as `pending`, and students can't see it until an admin approves it.
- When an admin edits a record, it is saved, approved and **locked**, and the crawler never overwrites a locked record.
- When an admin removes a record, it is soft-deleted (`deleted_at`), and the crawler never adds it back.
- Any other existing record is refreshed in place on each crawl and keeps its status.

**Adding a university adapter:** create a class in `crawler/adapters/` that subclasses `Adapter`, implement `crawl()`, add it to `ADAPTERS` in `adapters/__init__.py`, and add a fixture-based test in `tests/test_parsers.py`.

Sites that were checked and block automated requests (403) or didn't respond when this was written: NUST, COMSATS, QAU. PU and UET Lahore don't publish per-program pages that can be parsed.

## 4. Schedule it on GitHub Actions

1. Push this project to a GitHub repository.
2. Open **Settings → Secrets and variables → Actions** and add the two secrets `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`.
3. The workflow then runs on the 1st and 15th of every month. To run it now, open **Actions → Crawl universities → Run workflow**, which also lets you choose a dry run. Each run saves `crawl.json` as an artifact.

## 5. Tests

```bash
flutter analyze
flutter test                                   # unit + SQLite + widget tests
flutter test --update-goldens test/screens_test.dart   # re-render screen PNGs in test/goldens/
cd crawler && python -m pytest -q tests
```

---

## Design notes

The design idea is "a prospectus for the country". The app looks like a warm editorial prospectus, not a generic Material app:

- **Type:** Fraunces, a serif, is used for display text, with italic city names. Instrument Sans with tabular figures is used for the UI. Both fonts are bundled so they work offline.
- **Palette:** paper and ink tones, never pure black or white. Each city has its own accent, taken from its craft tradition:
  - Islamabad: *Margalla pine*
  - Lahore: *Mughal brick*
  - Multan: *kashi-tile blue*

  The selected city's accent tints the whole UI.
- **Covers:** when a university has no image, its cover shows its initials on a faint eight-point *khatam* tile pattern in the city's colour.
- **Motion:** one easing curve (power4-out), staggered list reveals, Hero covers between screens, and a spring on the save toggle. All of it turns off when the system asks for reduced motion.
- **Dark theme:** a "Night" palette (warm charcoal and bone) with the city accents lightened. It can be toggled from the drawer or **You**.
