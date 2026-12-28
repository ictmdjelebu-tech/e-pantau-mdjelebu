# e-PANTAU MDJ

**Sistem Pemantauan Tugasan dan Rondaan Berjadual - Majlis Daerah Jelebu**
*Pantau • Lapor • Tindakan*

e-PANTAU makes sure field monitoring work is **actually done within its deadline**, and
lets the Yang Dipertua (YDP) see it on one dashboard instead of opening every report.
One system covers both kinds of work (Pilihan C):

- **Pemantauan berkala:** recurring schedules, e.g. *Pemeriksaan Tandas Awam Kuala Klawang,
  Isnin & Khamis, sebelum 5.00 petang*. Tasks are generated automatically.
- **Arahan khas:** one-off directives from YDP or a Ketua Jabatan, e.g. *periksa longkang
  dalam tempoh 3 hari*.

Backend: **Google Sheets + Google Apps Script** (no Firebase, no server to maintain).
App: **Flutter** (Android / iOS / web). UI language: **Bahasa Melayu**.

➡️ **Deployment: see [SETUP.md](SETUP.md).**

---

## The four stages (from the proposal)

| Peringkat | In the system |
|---|---|
| **1. Penetapan tugasan** | Ketua Jabatan registers **Lokasi** (with GPS point and radius) and **Jadual** (task, site, officer, daily/weekly/monthly, days, deadline time, evidence required). Saving a schedule generates task instances for the next 7 days. |
| **2. Pegawai membuat pemantauan** | Officer opens **Tugasan Saya** → **MULA PEMANTAUAN** → GPS captured (distance to site shown, mock GPS rejected) → photos → condition *Baik / Sederhana / Perlu Tindakan* + notes → problems found → **HANTAR LAPORAN**. Date/time, GPS, officer, photos and notes are recorded. |
| **3. Pemantauan tempoh masa** | Every 15 minutes the server sends a reminder before the deadline, marks unreported tasks **LEWAT**, and sends **NOTIFIKASI KELEWATAN PEMANTAUAN** to the officer, Ketua Jabatan and YDP, in-app and by e-mail. |
| **4. Dashboard YDP** | Jumlah tugasan, Selesai mengikut jadual, Belum selesai, Lewat, **Kadar pematuhan**, 🟢/🟡/🔴 legend, late list, due in 24 h, compliance by department, officers with outstanding tasks, most-missed sites, open issues, YDP directives, daily trend. Tap any task to see officer, site, photos, report and history. |

### Also included

- **Isu susulan (follow-up issues):** an inspection can be **SELESAI** while the problem
  it found (e.g. *paip rosak*) stays open, is assigned to someone, and is tracked until
  resolved. YDP sees "monitoring done" and "problem unresolved" separately.
- **Leave / official duty:** Ketua Jabatan can **Tukar Pegawai**, **Jadual Semula** or
  **Batalkan** a task. A reason is mandatory and stored in **LogPerubahan**, so no false
  late notices are sent.
- **Status SELESAI (LEWAT):** a report sent after the deadline is accepted but counted as late.
- A scheduled visit cannot be reported before its day opens (a Thursday inspection done on
  Monday does not count).
- The original SpotMe features remain under **Lagi**: daily check-in/out, location sharing,
  live map, attendance reports (PDF).

## Roles

| Role | Main screens | Can do |
|---|---|---|
| **Pegawai** | Utama, Tugasan, Kehadiran, Lokasi, Sejarah | See own tasks, submit inspection reports, report issues, check in/out |
| **Ketua Jabatan** | Dashboard (own dept), Tugasan, Jadual & Lokasi, Isu, Lagi | Manage sites and schedules, issue directives, reassign/reschedule/cancel, handle issues, all for **own department only** |
| **YDP** | Dashboard (all depts), Tugasan, Isu, Lagi | See everything, issue **Arahan Khas YDP** to any officer |
| **Pentadbir Sistem** | Dashboard, e-PANTAU, Jabatan, Pengguna, Lagi (Laporan, Tetapan) | Users, departments, settings, plus everything YDP can see |

All permissions are enforced by the server, not just hidden in the app.

## Project structure

```
apps_script/               Google Apps Script backend (paste into the Sheet's script editor)
  Schema.gs                tabs, columns, default settings
  Db.gs                    Sheet table layer (typed columns, text-formatted cells)
  Code.gs                  doGet (web dashboard) / doPost router, action list, retry de-duplication, request log
  Auth.gs                  login, sessions, password rules + hashing, forgot-password codes, role scope
  Api.gs                   users, units, sites, photos, notifications, attendance, location logs, settings
  Monitoring.gs            schedules, tasks, reports, issues, 15-min sweep, e-mail, dashboard
  Setup.gs                 setup(), seedDemo(), clearTestData(), testSweep(), archiveNow() (owner only)
  Mail.gs                  e-mail sending, 07:00 daily digest, failure alerts
  Maintenance.gs           daily archive of old location logs / notifications
  Index.html Styles.html App.html   web dashboard served at the /exec URL
apps_script_tests/         Node mock of SpreadsheetApp/Drive/Mail + 54 scenario + 30 security/ops tests + fixture export
.github/workflows/         CI (tests on every push) and manual backend deploy
docs/OPERATIONS.md         runbook, incident log, postmortem template
docs/HANDOVER.md           how to hand the whole system (data, code, hosting, app) to a new owner
docs/MODUL_PEMASANGAN.md   installation module for the client's ICT staff (Malay)
docs/PANDUAN_PENGGUNA.md   user guide for officers, Ketua Jabatan, YDP and admins (Malay)
build_web.bat / build_apk.bat / api_url.bat   builds; ask for the /exec link once and keep it in api_url.txt
lib/
  config/app_config.dart   app name, API URL (--dart-define=EPANTAU_API_URL)
  services/api_client.dart POST to Apps Script, session token, redirect handling, retries with backoff
  services/                auth, task, monitoring (sites/schedules/reports/issues/dashboard), photo, ...
  models/                  task_model.dart (statuses, buckets), monitoring_models.dart, ...
  providers/               Riverpod state (tasks, monitoring, notifications with 1-min polling, ...)
  pages/officer/           my_tasks_page (Hari Ini / Akan Datang / Selesai), inspection_page (MULA PEMANTAUAN)
  pages/monitoring/        task_detail, manage_tasks, directive_form, schedules (+ sites), issues
  pages/ydp/               ydp_shell, ydp_dashboard_page
  pages/head_of_unit/      hou_shell + original unit pages
  pages/admin/             admin_shell, users, units, settings, reports
  widgets/epantau_widgets.dart  status colours, task tiles, KPI tiles, photo viewer
test/                      model contract tests (fixtures from the real backend), API client, screen smoke tests
```

## Data (Google Sheet tabs)

| Tab | Holds |
|---|---|
| Pengguna | users (role, department, hashed password) |
| Jabatan | departments |
| Lokasi | monitoring sites (category, GPS, radius) |
| Jadual | recurring schedules |
| Tugasan | every task instance (scheduled or directive) with status and deadline |
| Laporan | inspection reports (GPS, distance, condition, notes, photo links) |
| Isu | follow-up issues and their action history |
| LogPerubahan | reassign / reschedule / cancel records with reasons |
| Notifikasi | in-app notifications |
| Kehadiran, LogLokasi | attendance and location sharing (original features) |
| Tetapan | settings (deadline time, reminder hours, radius, e-mail on/off, ...) |
| Sesi | login sessions |

## Development

```bash
flutter pub get
flutter analyze
flutter test                                # 48 Dart tests
npm test                                    # 84 backend tests (run.js + security_ops.js)
node apps_script_tests/export_fixtures.js   # refresh test/fixtures after backend changes
flutter run --dart-define=EPANTAU_API_URL=https://script.google.com/macros/s/XXXX/exec
```

## Not yet built (Fasa 2 / 3 of the proposal)

- **QR code at each site** (extra proof of presence). It needs a scanner package and QR
  stickers per site; GPS + photo are in place now.
- **WhatsApp notifications.** These need a paid WhatsApp Business API; in-app + e-mail are in place.
- **Integration with other MDJ systems.**
- **Push notifications** while the app is closed. Without Firebase, the app checks for new
  notifications every minute while open; late notices also go by e-mail.

## License

Internal use by Majlis Daerah Jelebu (MDJ).
