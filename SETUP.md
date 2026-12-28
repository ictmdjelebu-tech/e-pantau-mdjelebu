# e-PANTAU MDJ: Deployment Guide (Google Sheets + Apps Script)

This guide takes you from **no Google account** to a working e-PANTAU MDJ system.
It takes about 30 minutes. You only need a web browser for the backend; the Flutter
toolchain is needed only to build the mobile app.

```
Flutter app (officer phone / YDP dashboard)
        │  HTTPS (JSON)
        ▼
Google Apps Script web app      ← code in apps_script/
  ├─ Google Sheet  = database (one tab per table)
  ├─ Google Drive  = inspection photos
  ├─ Trigger every 15 min = generate scheduled tasks, reminders, mark LEWAT,
  │                          07:00 daily digest, 02:00 archive of old logs
  └─ MailApp       = e-mail copies of notices, password reset codes, failure alerts
```

---

## 1. Create the Google account

1. Go to <https://accounts.google.com/signup> and create a **dedicated account for the
   system**, e.g. `epantau.mdj@gmail.com`. Do not use a personal account: the Sheet,
   the photos and the script all belong to this account.
2. Turn on **2-Step Verification** (Google Account → Security). Anyone who controls this
   account controls all e-PANTAU data.
3. Keep the password with Unit ICT. If MDJ later gets Google Workspace, the project can be
   moved to it (Workspace also raises the e-mail limit from 100 to 1,500 per day).

## 2. Create the database Sheet and paste the backend code

1. Signed in as that account, open <https://sheets.new>. Name the spreadsheet
   **e-PANTAU MDJ - Pangkalan Data**.
2. Menu **Extensions → Apps Script**. A new tab opens. Rename the project (top left) to
   **e-PANTAU MDJ API**.
3. Click the gear icon (**Project Settings**) and tick
   **"Show 'appsscript.json' manifest file in editor"**.
4. Back in the editor (**< >** icon), open `appsscript.json` and replace its contents with
   [`apps_script/appsscript.json`](apps_script/appsscript.json).
5. For each `.gs` file in [`apps_script/`](apps_script/), create a script file with the
   same name (**+** next to *Files* → *Script*, type the name without `.gs`) and paste
   the contents. You need these 9 script files:

   | File | What it contains |
   |---|---|
   | `Schema` | Tabs, columns and default settings |
   | `Db` | Read/write rows in the Sheet |
   | `Code` | Web app entry point and action list |
   | `Auth` | Login, sessions, passwords, access rules |
   | `Api` | Users, departments, sites, attendance, notifications, settings |
   | `Monitoring` | Schedules, tasks, reports, issues, the 15-minute sweep, YDP dashboard |
   | `Setup` | `setup()`, `seedDemo()`, `clearTestData()`, `testSweep()`, `showLinks()`, `archiveNow()`, `sendDigestNow()` |
   | `Mail` | E-mail sending, 07:00 daily digest, failure alerts |
   | `Maintenance` | Daily archive of old location logs and notifications |

   The default `Code.gs` already exists, so replace its contents rather than adding a second one.

   Then add the 3 HTML files of the web dashboard the same way (**+** next to *Files* →
   *HTML*, type the name without `.html`):

   | File | What it contains |
   |---|---|
   | `Index` | Page structure (served when the `/exec` link is opened in a browser) |
   | `Styles` | CSS |
   | `App` | JavaScript; calls the server with `google.script.run.api(...)` |
6. Click **Save** (disk icon).

> Alternative to copy-paste: deploy with clasp, see
> [Deploying the backend with clasp](#deploying-the-backend-with-clasp) below.

## 3. Run setup (creates the tabs, first admin, photo folder and trigger)

1. In the function dropdown at the top of the editor choose **`setup`**, then **Run**.
2. Google asks for permission. Click **Review permissions**, choose the account, then
   **Advanced → Go to e-PANTAU MDJ API (unsafe) → Allow**. The "unsafe" warning appears
   because the script is your own, not a published app.
3. Open **Execution log**. You should see:
   ```
   Akaun pentadbir dicipta: epantau.mdj@gmail.com / k7Rm2xQp9a (kata laluan sekali guna, wajib ditukar semasa log masuk pertama)
   Persediaan selesai. Pangkalan data: https://docs.google.com/spreadsheets/d/...
   ```
   The password is random and different on every new system. Copy it now: it is not stored
   anywhere in readable form. If it is lost, use **Lupa kata laluan?** with the admin e-mail.
4. Go back to the spreadsheet. It now has the tabs **Pengguna, Sesi, Jabatan, Lokasi,
   Jadual, Tugasan, Laporan, Isu, LogPerubahan, Notifikasi, Kehadiran, LogLokasi, Tetapan**.
5. *(Optional, for trying the system)* run **`seedDemo`**. It creates two departments,
   a YDP, two Ketua Jabatan, three officers (password `Demo@1234`, e-mails ending in
   `@demo.mdj`), four sites, four schedules and one YDP directive. Demo addresses never
   receive e-mail.
6. **Before going live**, run **`clearTestData`** to remove the demo data and everything entered
   while testing. It keeps only the settings (**Tetapan**) and the script owner's admin account,
   signs everyone out, and moves the photo folder and archive spreadsheets to the Drive trash.
   Make a copy of the spreadsheet first (**File → Make a copy**) if you might need the test data.

`setup()` is safe to run again. Run it after updating the code if new columns were added.

## 4. Deploy the web app

1. **Deploy → New deployment**. Click the gear next to *Select type* → **Web app**.
2. Description: `e-PANTAU v1`. **Execute as: Me**. **Who has access: Anyone**.
3. **Deploy**, then copy the **Web app URL** (it ends with `/exec`).
4. Paste the URL into a browser. You should see:
   `{"ok":true,"data":{"service":"e-PANTAU MDJ","time":"..."}}`

If instead the browser shows a **Google sign-in page**, access is not set to "Anyone"
(watch out: "Anyone *with Google account*" is a different option). The app then shows
"Tiada sambungan ke pelayan", and the browser console shows a CORS error. Fix it under
**Deploy → Manage deployments → (pencil) Edit → Who has access: Anyone → Version: New
version → Deploy**. Test it in a private/incognito window, where you are not signed in.

"Anyone" is required so the phone app can reach the script. Every action except login,
registration and the department list still requires a valid session token. See
[Security](#security).

**Updating the backend later:** edit the code, then **Deploy → Manage deployments →
(pencil) Edit → Version: New version → Deploy**. The URL stays the same. If you skip
this step the app keeps running the old code.

## 5. Point the app at the backend

Pick one:

- **Build-time (recommended for release):**
  ```bash
  flutter build apk --release --dart-define=EPANTAU_API_URL=https://script.google.com/macros/s/XXXX/exec
  ```
- **Hard-code it:** set `defaultApiUrl` in [`lib/config/app_config.dart`](lib/config/app_config.dart).
- **On the device:** on the login screen tap **Tetapan pelayan** and paste the URL
  (useful for testing; stored on that device only).

Then run it:
```bash
flutter pub get
flutter run                       # Android phone with USB debugging
flutter run -d chrome --dart-define=EPANTAU_API_URL=...   # web (YDP dashboard on a PC)
```

> **Two front ends, one backend.** Opening the `/exec` URL in a browser shows the
> **web dashboard** (`Index.html`: login, Ringkasan, Tugasan, Isu, Laporan, Arahan Baharu)
> for Admin / YDP / Ketua Jabatan; officers see a read-only list of their tasks there.
> Field work (GPS, camera, photo reports, attendance, live map) stays in the Flutter app,
> so changes to those screens still need a new APK or web build. `/exec?health=1` returns
> the JSON health check. Always give the app the `/exec` URL: `/dev` works only for the
> script owner while signed in, and the login screen rejects URLs that don't end in `/exec`.

### Releasing a new app version

1. Bump `version:` in `pubspec.yaml` (e.g. `3.3.0+4`; the number after `+` must increase)
   and `appVersion` / `appBuild` in `lib/config/app_config.dart`.
2. `flutter test`
3. Web: `build_web.bat` (see below). It asks for the `/exec` link once and keeps it in
   `api_url.txt` (git-ignored); delete that file to switch to another backend.
4. Android (optional): `build_apk.bat` → `build/app/outputs/flutter-apk/app-release.apk`.
   The app ID is `mdj.epantau`. Releases are signed with the owner's key from
   `android/key.properties`; without it the build falls back to the debug key and prints a
   warning. Creating the key is in [docs/MODUL_PEMASANGAN.md](docs/MODUL_PEMASANGAN.md).
   Keep the keystore safe: Android only installs updates signed with the same key.

The backend needs a new deployment only when files in `apps_script/` change (§4,
*Updating the backend later*).

### Hosting the web version (free, Netlify Drop)

This is the main way into the system for everyone, officers included: it runs in Chrome,
Safari, Edge or Firefox on phones and PCs, with the camera and GPS. Users can add it to the
home screen so it opens like an app. The APK is optional.

1. `build_web.bat` → `build/web/`
2. Sign in at <https://app.netlify.com> → **Add new site → Deploy manually** → drag the
   `build/web` folder onto the page. You get an HTTPS link; rename it under
   **Site configuration → Change site name** (e.g. `epantau-mdj.netlify.app`).
   HTTPS is required, because browsers block GPS and the camera on plain HTTP.
3. To update: rebuild, then on the site's **Deploys** page drag the new `build/web` folder
   in. The link stays the same.

The web app calls the backend with `text/plain` POSTs (no CORS preflight), so it works
as long as the web app's access is **Anyone**. Drive photos may not preview in some
browsers; the photo viewer offers **Buka gambar** to open them directly.

## 6. First login and go-live checklist

1. Log in with the admin account and the one-time password from step 3. You must change the password.
2. **Jabatan** tab: create the MDJ departments.
3. **Pengguna** tab: create accounts. Each person gets a temporary password and changes
   it on first login. Create the **YDP** account with YDP's **real e-mail address**, because
   late-task e-mails go there. Ketua Jabatan need real addresses too.
4. Log in as a Ketua Jabatan → **Jadual** tab → **Lokasi**: register each monitoring site.
   Use *Guna lokasi semasa* while standing at the site to record its GPS point.
5. **Jadual Pemantauan**: create the recurring schedules (e.g. *Pemeriksaan Tandas Awam,
   Isnin & Khamis, sebelum 17:00*). Tasks for the next 7 days appear immediately.
6. Admin → **Lagi → Tetapan Sistem** → **Jalankan semakan tarikh akhir sekarang** to check that the sweep
   works. After that it runs by itself every 15 minutes.

## How the automation works

| When | What the sweep does |
|---|---|
| Every 15 min | Creates missing task instances from active schedules (today − 2 to today + 7 days) |
| `reminderHoursBefore` (default 2 h) before a deadline | In-app reminder to the officer, once |
| Deadline passed with no report | Status → **LEWAT**, notifies officer, Ketua Jabatan, YDP and whoever issued the task, plus **one e-mail per recipient per sweep** listing all newly late tasks |
| About 07:00 | **One e-mail per officer** listing today's tasks (and any that are LEWAT) |
| About 02:00 | Removes expired login sessions; moves location logs and notifications older than 90 days to the spreadsheet **e-PANTAU MDJ - Arkib &lt;year&gt;** (`showLinks()` prints its link) |

If the sweep or a daily job fails, every admin and the script owner get an e-mail
**AMARAN: … gagal** (at most once per job every 6 hours). See [docs/OPERATIONS.md](docs/OPERATIONS.md).

### Notifications: in-app and e-mail

Every notice appears in the app's **Notifikasi** list. These are also sent by e-mail:

| Event | Who gets the e-mail |
|---|---|
| New task / directive (Arahan YDP) | The officer |
| Task reassigned | The new officer and the previous one |
| Task rescheduled or cancelled | The officer |
| Task becomes LEWAT | The officer (one summary per sweep), Ketua Jabatan, YDP, the person who issued it |
| Follow-up issue reported / assigned / status changed | Ketua Jabatan / the person assigned / the reporter |
| New self-registration | Admins |
| Every morning | Each officer: today's tasks |
| Password changed or reset | The account owner |

The 2-hour reminders stay in-app only; the morning digest covers them by e-mail. This keeps
e-mail within the daily limit. When only 10 e-mails are left for the day, ordinary notices
stop, so password reset codes and failure alerts can still go out. Turn all notice e-mails
off with `emailNotifications` in **Lagi → Tetapan Sistem**. Accounts ending in `@demo.mdj`
never receive e-mail.

### Passwords

- At least **8 characters with letters and numbers**. Common passwords, and passwords that contain
  the e-mail name, are refused.
- **Change password**: needs the current password; other devices are signed out and the user
  gets an e-mail notice.
- **Lupa kata laluan?** on the login screen (app and web): the user enters their e-mail and receives
  a **6-digit code** valid for 15 minutes. The code can be used once, 5 wrong tries cancel it,
  and at most 3 codes are sent per e-mail per hour. The screen gives the same answer whether or
  not the e-mail is registered. After a reset, the account is signed out everywhere.
- There is **no admin reset**. A user who has lost access to their e-mail needs an admin to
  change their e-mail address in **Pengguna**, after which they can use *Lupa kata laluan?*.

Tasks have fixed IDs (`<scheduleId>_<yyyymmdd>`), so running the sweep twice never creates
duplicates. A report submitted after the deadline is recorded as **SELESAI (LEWAT)**.
Reassigning or rescheduling a task requires a reason. The reason is stored in
**LogPerubahan**, and rescheduling a LEWAT task re-opens it so no false late notice is sent.

## Limits of the free Google account

| Limit | Value (gmail.com) | What it means for e-PANTAU |
|---|---|---|
| E-mails per day | 100 recipients | Morning digest = 1 per officer; other notices a few per day. Fine up to about 60 officers; above that use Google Workspace (1,500/day) |
| Trigger run time | 90 min per day | Each sweep takes seconds; fine for one Majlis |
| Script run time | 6 min per request | Reports with 5 photos take ~5-10 s |
| Spreadsheet size | 10 million cells | Location logs and notifications are archived automatically after 90 days; tasks and reports stay for several years |
| Speed | ~1-3 s per request | Screens refresh on pull-down; notifications are checked every minute |

## Backups

- The Sheet has **File → Version history**. You can restore any earlier state.
- Monthly: **File → Download → Microsoft Excel** and keep a copy on an MDJ server.
- Photos are in Drive folder **e-PANTAU MDJ - Gambar**, one sub-folder per month.

## Security

- Passwords are stored as salted SHA-256 hashes (300 rounds), never in plain text.
- Login creates a random session token valid for 60 days (`sessionDays` in the **Tetapan** sheet tab).
  Deactivating a user, changing or resetting a password ends their other sessions.
- Login: 5 wrong passwords lock that e-mail for 15 minutes. Self-registration: at most 10 per hour.
- Uploads: only real JPEG, PNG or WebP images up to 5 MB (checked from the file's bytes);
  the server names the file. Photo links stored in records must be ones the system created.
- Text that starts with `=`, `+`, `-` or `@` is stored with a leading `'` so the Sheet never runs it as a formula.
- Officers see colleagues' names only, not their phone numbers, e-mail or location.
- Maintenance functions (`setup`, `seedDemo`, `archiveNow`, …) refuse to run unless started by the
  script owner from the editor, because any public function could otherwise be called from a browser.
- A retried request (same `requestId`) is answered from a 6-hour cache instead of being saved twice.
- Every action checks the role on the server. Officers only see their own tasks, a
  Ketua Jabatan only sees their department, and YDP and admin see everything.
- Mock GPS is rejected on the server unless an admin allows it in **Lagi → Tetapan Sistem**.
- Inspection photos are shared as "anyone with the link can view" so the app can display
  them. The links are long random IDs and are not listed anywhere public.
- Do **not** give other people edit access to the spreadsheet. Anyone who can edit it can
  change data directly and bypass the app's rules.

## Testing the backend without deploying

The backend can be run locally against an in-memory mock of Google's services:

```bash
npm test                                   # both backend suites below
node apps_script_tests/run.js              # 54 scenario tests (roles, sweep, LEWAT, reports, dashboard, HTML page, rate limits)
node apps_script_tests/security_ops.js     # 30 tests: uploads, passwords, reset codes, e-mail, retries, archive, test-data wipe
node apps_script_tests/export_fixtures.js  # refresh test/fixtures/*.json from the real backend code
flutter test                               # Dart models, API client (incl. retries) and screen smoke tests
```

## Version control and CI

The project is a git repository. To keep a copy on GitHub (recommended, **private**):

1. On <https://github.com/new> create a **private** repository, e.g. `epantau-mdj`, with no README.
2. In this folder: `git remote add origin https://github.com/<you>/epantau-mdj.git` then `git push -u origin main`.
3. Every push runs **Actions → CI** (backend tests, `flutter analyze`, `flutter test`). Deploy only when it is green.

## Deploying the backend with clasp

Instead of copy-pasting files into the editor:

1. One time on this PC: `npm install -g @google/clasp@2.4.2`, then `clasp login` (use the system account).
2. Enable the Apps Script API for that account at <https://script.google.com/home/usersettings>.
3. `copy .clasp.json.example .clasp.json` and put the Script ID (Apps Script → Project Settings) in it.
   `.clasp.json` is ignored by git.
4. Find the web app's **Deployment ID** (Deploy → Manage deployments) and run once:
   `setx EPANTAU_DEPLOYMENT_ID "AKfy…"`, then open a new terminal.
5. From then on: **`deploy_backend.bat`** runs the tests, uploads `apps_script/` and updates the
   existing deployment, so the `/exec` URL does not change.

From GitHub instead (**Actions → Deploy backend → Run workflow**): add the repository secrets
`CLASPRC_JSON` (contents of `%USERPROFILE%\.clasprc.json` after `clasp login`), `SCRIPT_ID` and
`DEPLOYMENT_ID` first. Treat `CLASPRC_JSON` like a password: it gives access to the account's scripts.
