# e-PANTAU MDJ: Handover checklist

Goal: the new owner (supervisor / client) has **full control** of every part of the system:
data, code, UI, hosting and the Android app, with nothing left depending on the developer.

## 1. What the system is made of

| Part | Where it lives | Who must own it after handover |
|---|---|---|
| Database | Google Sheet "e-PANTAU MDJ - Pangkalan Data" | New owner's Google account |
| Backend + web dashboard | Apps Script project attached to that Sheet (`apps_script/` in this repo) | Moves with the Sheet |
| `/exec` web app link | The Apps Script deployment | Re-created by the new owner if the account changes (see 3B) |
| Photos | Drive folder "e-PANTAU MDJ - Gambar" | New owner's Google account |
| Archives | Spreadsheets "e-PANTAU MDJ - Arkib YYYY" | New owner's Google account |
| Scheduled jobs | Apps Script trigger `sweepTrigger` (every 15 min) | Re-created by the new owner (`installTriggers()`) |
| Source code | This repository (Flutter app + backend + tests + docs) | New owner's GitHub / copy of the folder |
| Web version of the app | Netlify site (`build\web`) | New owner's Netlify account |
| Android app | `app-release.apk` built from this repo | Rebuilt and signed with the new owner's key (see 5) |

## 2. Source code (lets them rewrite code, UI and UX)

Give the **whole project folder including the hidden `.git` folder** (zip
`C:\Users\ridhw\Documents\SpotMe_MDJ` without the `build` folder), or push it to a private
GitHub repository and transfer that repository to them (GitHub → Settings → Transfer ownership).
The `.git` folder keeps the full change history.

Where to change what:

| To change | Edit |
|---|---|
| Phone app / Flutter web screens (UI, UX) | `lib/pages/`, `lib/widgets/`, colours in `lib/theme/` (see `design-system/`) |
| Browser dashboard at `/exec` | `apps_script/Index.html`, `Styles.html`, `App.html` |
| Business rules, roles, API | `apps_script/*.gs` (start with `Code.gs`: list of all actions) |
| Database columns | `apps_script/Schema.gs`, then run `setup()` (adds columns, never deletes) |
| E-mails | `apps_script/Mail.gs` |

Run `npm test` and `flutter test` after every change. See `SETUP.md` and `README.md`.

## 3. Google side (lets them rewrite the database and backend)

### 3A. If the system runs on its own Google account (e.g. `epantau.mdj@gmail.com`) - easiest

1. Hand over that account: change its password and recovery phone/e-mail to the new owner's,
   and remove your devices (myaccount.google.com → Security).
2. Nothing else breaks: Sheet, script, photos, trigger and the `/exec` link stay the same.

### 3B. If it runs on the developer's personal account - transfer ownership

1. Sheet: **Share** → add the new owner as *Editor* → next to their name choose
   **Transfer ownership** → they accept the e-mail. The Apps Script project moves with the Sheet.
2. Do the same for the Drive folder **e-PANTAU MDJ - Gambar** (and the files inside it) and each
   **Arkib** spreadsheet.
3. The new owner, in the Apps Script editor: run `setup()` (re-creates the trigger under their
   account and accepts permissions), then **Deploy → New deployment → Web app**, *Execute as: Me*,
   *Who has access: Anyone*. This gives a **new `/exec` link**.
4. Delete `api_url.txt` (if present) and run `build_web.bat`, which asks for the new link; rebuild
   the APK too if it is used, and redeploy Netlify. Old builds stop working once the old deployment
   is archived.
5. The developer then removes their own access and deletes their trigger.

### In both cases

- In the app (**Pengguna**), change the admin account's e-mail to the new owner's and use
  **Lupa kata laluan?** to set a password only they know. Deactivate the developer's accounts.
- Use the new owner's account for `clasp login` and the GitHub secrets if they use automated deploys.

## 4. Web hosting (Netlify)

Netlify → Site configuration → **Transfer site** to the new owner's team, or they create their own
site by dragging `build\web` onto Netlify Drop (the web address will change; tell users).

## 5. Android app (optional - users normally use the web version)

- The app ID is `mdj.epantau`.
- Release builds are signed with the key named in `android/key.properties`. The **client** creates
  and keeps that key (steps in `docs/MODUL_PEMASANGAN.md`, Bahagian G). Without it, `build_apk.bat`
  falls back to the debug key and prints a warning; such an APK is for testing only. Apps signed with
  a different key cannot update each other, so create the key once, before giving the APK to users.

## 6. Ownership of the work

Who owns the code and data (developer, supervisor's company, or the client Majlis Daerah Jelebu)
is decided by your agreement, not by these files. Agree on it in writing as part of the handover.
No licence file is included; add one if the owner wants to state the terms.

## 7. Done when

- [ ] New owner opens the Sheet, the Apps Script editor and the Drive folder from **their** account
- [ ] `/exec` link works in an incognito window; admin login uses their e-mail
- [ ] Trigger `sweepTrigger` listed under **their** account (Apps Script → Triggers)
- [ ] They can build: `npm test`, `flutter test`, `build_web.bat` (and `build_apk.bat` if the APK is used)
- [ ] Netlify site and GitHub repository are in their accounts
- [ ] Developer's access and accounts removed
