// e-PANTAU MDJ - E-mail (MailApp)
//
// A consumer Gmail account may send 100 e-mails a day (Workspace: 1,500). Ordinary notices
// stop when only MAIL_RESERVE are left, so password-reset codes and failure alerts
// (critical) can still go out late in the day.

const MAIL_RESERVE = 10;

/**
 * Sends one e-mail. Never throws: a failed e-mail must not undo the action that caused it.
 * @param {string} to
 * @param {string} subject  without the "[e-PANTAU MDJ]" prefix
 * @param {string} innerHtml  already-escaped HTML for the message body
 * @param {{critical?: boolean}=} opts
 * @return {boolean} true if handed to MailApp
 */
function sendMail_(to, subject, innerHtml, opts) {
  const critical = !!(opts && opts.critical);
  if (!to) return false;
  if (/@demo\.mdj$/i.test(String(to))) return false; // seedDemo() accounts have no real mailbox
  try {
    const left = MailApp.getRemainingDailyQuota();
    if (left < 1 || (!critical && left <= MAIL_RESERVE)) {
      console.warn('E-mel tidak dihantar (kuota harian hampir habis): ' + subject);
      return false;
    }
    MailApp.sendEmail({
      to: to,
      subject: '[e-PANTAU MDJ] ' + subject,
      htmlBody: mailLayout_(innerHtml),
      name: 'e-PANTAU MDJ',
    });
    return true;
  } catch (e) {
    console.error('sendMail_', subject, e && e.stack);
    return false;
  }
}

function mailLayout_(inner) {
  return (
    '<div style="font-family:Arial,sans-serif;font-size:14px;line-height:1.5;color:#0f172a">' +
    inner +
    '<p style="color:#64748b;font-size:12px;margin-top:24px">e-PANTAU MDJ - Majlis Daerah Jelebu. ' +
    'E-mel ini dijana secara automatik, sila jangan balas.</p></div>'
  );
}

function emailsEnabled_() {
  return !!getSettings_().emailNotifications;
}

function greeting_(user) {
  return '<p>Assalamualaikum / Salam sejahtera ' + escapeHtml_((user && user.name) || '') + ',</p>';
}

/** E-mail copy of an in-app notification (used by notify_ with {email: true}). */
function emailNotice_(user, title, body) {
  if (!user || !user.email || !user.isActive || !emailsEnabled_()) return false;
  return sendMail_(
    user.email,
    title,
    greeting_(user) +
      '<p><b>' + escapeHtml_(title) + '</b></p>' +
      '<p>' + escapeHtml_(body) + '</p>' +
      '<p>Sila buka aplikasi e-PANTAU untuk butiran lanjut.</p>'
  );
}

// ---------------------------------------------------------------------------
// Daily digest: one e-mail per officer at about 07:00 listing today's tasks.
// Reminders 2 hours before a deadline stay in-app only; sending each of them by
// e-mail as well would use up the daily quota.
// ---------------------------------------------------------------------------

function sendDailyDigest_() {
  if (!emailsEnabled_()) return 0;
  const today = todayYmd_();
  const endOfDay = localDateTime_(addDaysYmd_(today, 1), '00:00').toISOString();
  const open = ['pending', 'inProgress', 'late'];
  const byOfficer = {};
  db_('tasks')
    .where(
      (t) =>
        open.indexOf(t.status) !== -1 &&
        t.dueDate &&
        (t.status === 'late' || t.dueDate < endOfDay) &&
        (!t.startAt || t.startAt < endOfDay)
    )
    .forEach((t) => (byOfficer[t.assignedTo] = byOfficer[t.assignedTo] || []).push(t));

  let sent = 0;
  Object.keys(byOfficer).forEach((userId) => {
    const user = db_('users').get(userId);
    if (!user || !user.isActive || !user.email) return;
    const tasks = byOfficer[userId].sort((a, b) => String(a.dueDate).localeCompare(String(b.dueDate)));
    const late = tasks.filter((t) => t.status === 'late').length;
    const rows = tasks
      .map(
        (t) =>
          '<tr><td style="padding:6px;border:1px solid #ddd">' + escapeHtml_(t.title) +
          (t.siteName ? '<br><small>' + escapeHtml_(t.siteName) + '</small>' : '') + '</td>' +
          '<td style="padding:6px;border:1px solid #ddd">' + formatMy_(t.dueDate) + '</td>' +
          '<td style="padding:6px;border:1px solid #ddd">' + (t.status === 'late' ? '<b style="color:#b91c1c">LEWAT</b>' : 'BELUM SELESAI') + '</td></tr>'
      )
      .join('');
    const ok = sendMail_(
      user.email,
      'Tugasan hari ini (' + tasks.length + ')' + (late ? ' - ' + late + ' lewat' : ''),
      greeting_(user) +
        '<p>Berikut tugasan anda untuk hari ini:</p>' +
        '<table style="border-collapse:collapse"><tr style="background:#f3f3f3">' +
        '<th style="padding:6px;border:1px solid #ddd;text-align:left">Tugasan</th>' +
        '<th style="padding:6px;border:1px solid #ddd;text-align:left">Tarikh akhir</th>' +
        '<th style="padding:6px;border:1px solid #ddd;text-align:left">Status</th></tr>' +
        rows + '</table><p>Sila laksanakan dan hantar laporan melalui aplikasi e-PANTAU.</p>'
    );
    if (ok) sent++;
  });
  return sent;
}

// ---------------------------------------------------------------------------
// Failure alerts for background jobs (at most one e-mail per job every 6 hours).
// ---------------------------------------------------------------------------

function reportFailure_(job, err) {
  const message = (err && err.message) || String(err);
  console.error('GAGAL: ' + job, err && err.stack);
  const cache = CacheService.getScriptCache();
  const key = 'alert:' + job;
  if (cache.get(key)) return;
  cache.put(key, '1', 21600);

  const recipients = {};
  try {
    db_('users')
      .where((u) => u.isActive && u.role === ROLES.ADMIN && u.email)
      .forEach((u) => (recipients[normaliseEmail_(u.email)] = true));
  } catch (e) {
    // The database itself may be what failed; fall back to the script owner below.
  }
  try {
    recipients[normaliseEmail_(Session.getEffectiveUser().getEmail())] = true;
  } catch (e) {
    // ignore
  }
  Object.keys(recipients)
    .filter((e) => e)
    .forEach((to) =>
      sendMail_(
        to,
        'AMARAN: ' + job + ' gagal',
        '<p><b>' + escapeHtml_(job) + '</b> gagal pada ' + formatMy_(nowIso_()) + '.</p>' +
          '<p>Ralat: <code>' + escapeHtml_(message) + '</code></p>' +
          '<p>Semak <i>Executions</i> dalam editor Apps Script untuk butiran, dan catat insiden dalam ' +
          '<code>docs/OPERATIONS.md</code>. Amaran seterusnya untuk tugas yang sama akan dihantar selepas 6 jam.</p>',
        { critical: true }
      )
    );
}
