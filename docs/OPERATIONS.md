# e-PANTAU MDJ: Operations runbook

For whoever looks after the system (Pentadbir Sistem / Unit ICT). Keep it short and up to date.

## What runs by itself

| When (Malaysia time) | Job | Where it lives |
|---|---|---|
| Every 15 minutes | Create scheduled tasks, 2-hour reminders (in-app), mark **LEWAT**, late e-mails | `sweepTrigger` → `runSweep_` (Monitoring.gs) |
| Daily ~07:00 | One e-mail per officer listing today's tasks | `sendDailyDigest_` (Mail.gs) |
| Daily ~02:00 | Delete expired sessions; move location logs and notifications older than 90 days to the archive spreadsheet "e-PANTAU MDJ - Arkib YYYY" | `archiveOldRows_` (Maintenance.gs) |

If any of these fails, every admin and the script owner get an e-mail **"AMARAN: … gagal"**
(at most one per job every 6 hours).

## Where to look

- **Apps Script editor → Executions**: every request is logged as `{"action":…,"ms":…,"ok":…}`.
  Lines starting with `LAMBAT` took more than 5 seconds. Failed runs are marked red.
- **Script owner's Gmail**: alert e-mails, and Google's own daily "trigger failure" summary.
- **The Sheet**: data. Never reorder or rename columns; add columns only at the end and run `setup()` again.
- `showLinks()` in the editor prints the Sheet, photo folder and archive links.

## Limits to keep in mind

| Limit | Value | What happens |
|---|---|---|
| E-mails per day (gmail.com) | 100 (Workspace: 1,500) | When 10 are left, ordinary notices stop; reset codes and alerts still go. In-app notices are never affected. |
| Script run time | 6 minutes per run | Archive keeps tabs small; watch for `LAMBAT` lines. |
| Cells per spreadsheet | 10 million | Archive moves old logs out every night. |

## When something breaks

1. **Write down** the time, what users saw, and the alert text (table below).
2. **Check Executions** for the failing function and the error message.
3. **Common causes**
   - *"Tab … tiada"* → a tab was renamed or deleted: restore it from the Sheet's version history, or run `setup()`.
   - *Authorization required* → open the editor, run `showLinks()` once and accept the permissions.
   - *Service invoked too many times / quota* → wait until the next day; check for a loop or an unusually large import.
   - *Users cannot log in at all* → check the web app is deployed with **Who has access: Anyone**.
4. **Roll back** if a new version caused it: Deploy → Manage deployments → Edit → Version: pick the previous one → Deploy. The URL stays the same.
5. **Test the fix** (`npm test`, then `deploy_backend.bat` or the GitHub "Deploy backend" action).
6. **Write a short postmortem** (template below) within a week.

## Incident log

| Date | What happened | Impact | Fixed by | Postmortem |
|---|---|---|---|---|
| | | | | |

## Postmortem template

```
Title:
Date / duration:
Impact: who could not do what, for how long
Timeline: detected (how?), diagnosed, fixed
Root cause:
What went well / what went badly:
Actions (owner, due date):
```
Blameless: describe what the system allowed to happen, not who made a mistake.
