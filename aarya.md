# aarya.md – Super Admin (Collector Office) work log

**Owner:** Aarya · **Branch:** `Aarya` · **Folder:** `super_admin/`

## What this file is for

This is my working record for the Super Admin website. It answers four questions in one place:

1. What exists in the project today (module analysis).
2. What I built, step by step, and whether each step is done.
3. How to run it.
4. What is still open, and what was **not** verified.

Nothing in the other folders was changed. Only `super_admin/` and this file were added.

---

## 1. Module analysis

| Module | Owner | Branch | State | What it contains |
|---|---|---|---|---|
| Super Admin | Aarya | `Aarya` | **Built here** | Empty folder skeleton on `main`; now a full app |
| Admin (Panchayat) | Santhosh | `Santhosh` | Pushed, UI-only | Flutter pages for dashboard, vehicles, owners, drivers, disposal points, assignments, live GPS, trips, photos, alerts, reports, settings. Uses an **in-memory demo store**. No Supabase calls. No `pubspec.yaml`. |
| Vehicle App | Madan | `Madan` | Pushed, working app | Android/web app with login (plate scan + PIN), trip workflow, GPS tracking, offline sync, photo + ML check. Includes the **real Supabase schema** (`vehicle/supabase/schema.sql`). |
| Vehicle | – | `main` | Empty skeleton | Folders only |
| Shared | – | `main` | Empty skeleton | Folders only |

### Key facts taken from that analysis

- **Database tables** (Madan): `panchayats`, `vehicles`, `drivers`, `disposal_locations`, `trips`, `gps_logs`, `alerts`. Photos go to the private bucket `disposal-photos`.
- **Stored values:** statuses and alert types are saved as the enum name, for example `inTransit`, `unexpectedStoppage`. Super Admin parses exactly these.
- **Trip lifecycle (7 stages):** assigned → started → collectionCompleted → inTransit → disposalPending → completed / cancelled.
- **Live GPS:** the driver app updates `vehicles.last_known_lat/lng`, so Super Admin reads the vehicle row and gets realtime pushes.
- **Gap found:** the schema only has Row Level Security rules for drivers. A Super Admin login would see **no data** until extra rules are added (step 2 below).
- **Look and feel:** Santhosh's colours and sidebar style were reused so both portals look like one product.

## 2. What was built, step by step

| # | Step | Status |
|---|---|---|
| 1 | Analyse all branches and the Supabase schema | Done |
| 2 | `super_admin/supabase/super_admin_policies.sql`: role table `app_profiles`, `is_super_admin()`, read access to all 7 tables, edit Panchayats, resolve alerts, photo access, realtime | Done |
| 3 | Project setup: `pubspec.yaml` (same package versions as the Driver app), `.gitignore`, `analysis_options.yaml` | Done |
| 4 | Models that match the schema columns 1:1 | Done |
| 5 | Data layer: one repository interface, a **Supabase** version and a **Demo** version; one store (`ChangeNotifier`) with auto-refresh every 30 s plus realtime | Done |
| 6 | Shared look: theme, status badges, stat cards, tables, filters | Done |
| 7 | Login (only users with role `super_admin` are let in) | Done |
| 8 | App shell: sidebar on large screens, drawer on small screens, refresh, sign out, demo banner | Done |
| 9 | **Dashboard**: 6 key numbers, latest open alerts, Panchayat overview | Done |
| 10 | **Panchayats**: add, edit, suspend/activate, search | Done |
| 11 | **Vehicles**: all Panchayats, filters, document-expiry flag, last GPS time | Done |
| 12 | **Live GPS**: OpenStreetMap map, all vehicles, offline detection, click-to-focus | Done |
| 13 | **Trips**: filters, details, disposal photo (private bucket, signed link) | Done |
| 14 | **Alerts**: filters, resolve with remarks | Done |
| 15 | **Reports**: per-Panchayat summary for 7/30/90 days/all, copy as CSV | Done |
| 16 | Unit tests for parsing and store behaviour (`test/super_admin_test.dart`) | Done – 4/4 pass |
| 17 | Install Flutter 3.50.1 (`C:\srclutter`) and create the web platform files | Done |
| 18 | `flutter analyze` (0 issues) and `flutter build web --release` | Done. Not yet clicked through in a browser, and not tested against a live Supabase |

## 3. How to run

```bash
cd super_admin

# one time: generate the web platform files
flutter create . --platforms=web --project-name super_admin

flutter pub get

# Demo mode (no Supabase, sample data)
flutter run -d chrome

# Live mode
flutter run -d chrome --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

After `flutter create`, delete the generated `test/widget_test.dart` (it refers to a `MyApp` class that does not exist here), then run `flutter analyze` and `flutter test`.

**Database setup (in this order), in the Supabase SQL Editor:**

1. `vehicle/supabase/schema.sql` (Madan's file)
2. `super_admin/supabase/super_admin_policies.sql`
3. Supabase → Authentication → create your user, then run the `insert into public.app_profiles ...` line at the bottom of the policies file with that user's id.

Use only the **anon** key in the website. Never put the service-role key in this app.

## 4. Open items and honest limits

- **Verified:** analyzer clean, 4 unit tests pass, release web build succeeds. **Not verified:** a manual click-through in the browser, and anything against a real Supabase project (needs your URL, key and the SQL run).
- **Creating a Panchayat login is not done here.** Creating users needs the service-role key, which must never be in a website. Today the Super Admin creates the Panchayat record; the Panchayat admin's login is created in the Supabase dashboard (invite user, then add an `app_profiles` row with role `panchayat_admin`). A proper fix is a small Supabase Edge Function.
- **Santhosh's Admin portal is still on demo data.** It must be connected to Supabase before Super Admin shows real data from Panchayats.
- **Sessions:** the site asks for sign-in on every visit (simple and safe).
- **Reports** are on-screen plus CSV copy. PDF export is not included.
- Trip list loads the latest 1000 trips and alerts to keep the page fast.
