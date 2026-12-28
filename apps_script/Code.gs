// e-PANTAU MDJ - Web app entry point
//
// Two ways in, one set of handlers (handle_):
//
// 1) Flutter app (APK / web build):  POST <web app URL>
//      body (text/plain): {"action": "tasks.list", "token": "...", "params": {...}}
//    and receives:        {"ok": true, "data": ...}  or  {"ok": false, "error": "..."}
//
// 2) Browser:  GET <web app URL>  ->  Index.html (web dashboard, HtmlService).
//    The page calls the same actions with  google.script.run.api({action, token, params}).
//
//    GET <web app URL>?health=1  ->  JSON health check.
//
// NOTE: every top-level function WITHOUT a trailing underscore can be called from any
// browser with google.script.run. Keep helpers private (name_) and guard maintenance
// functions with assertOwner_() (see Setup.gs).

// action -> { fn(params, user, req), roles?, public?, write? }
// Built on first use: Apps Script loads files in order, so handlers from
// other files may not exist yet when this file's top level runs.
let _routes = null;

function routes_() {
  if (_routes) return _routes;
  _routes = {
  'auth.login': { fn: authLogin_, public: true, write: true },
  'auth.register': { fn: authRegister_, public: true, write: true },
  'auth.me': { fn: (p, u) => publicUser_(u) },
  'auth.logout': { fn: authLogout_, write: true },
  'auth.changePassword': { fn: authChangePassword_, write: true },
  'auth.requestReset': { fn: authRequestReset_, public: true, write: true },
  'auth.confirmReset': { fn: authConfirmReset_, public: true, write: true },

  'users.list': { fn: usersList_ },
  'users.get': { fn: usersGet_ },
  'users.create': { fn: usersCreate_, roles: [ROLES.ADMIN], write: true },
  'users.update': { fn: usersUpdate_, write: true },
  'users.delete': { fn: usersDelete_, roles: [ROLES.ADMIN], write: true },
  'users.updateLocation': { fn: usersUpdateLocation_, write: true },

  'units.list': { fn: unitsList_, public: true }, // needed by the registration form
  'units.get': { fn: unitsGet_ },
  'units.save': { fn: unitsSave_, roles: [ROLES.ADMIN], write: true },
  'units.delete': { fn: unitsDelete_, roles: [ROLES.ADMIN], write: true },

  'sites.list': { fn: sitesList_ },
  'sites.save': { fn: sitesSave_, roles: MANAGERS, write: true },
  'sites.delete': { fn: sitesDelete_, roles: MANAGERS, write: true },

  'schedules.list': { fn: schedulesList_, roles: MANAGERS },
  'schedules.save': { fn: schedulesSave_, roles: MANAGERS, write: true },
  'schedules.delete': { fn: schedulesDelete_, roles: MANAGERS, write: true },

  'tasks.list': { fn: tasksList_ },
  'tasks.get': { fn: tasksGet_ },
  'tasks.create': { fn: tasksCreate_, roles: MANAGERS, write: true },
  'tasks.updateStatus': { fn: tasksUpdateStatus_, write: true },
  'tasks.addProgress': { fn: tasksAddProgress_, write: true },
  'tasks.reassign': { fn: tasksReassign_, roles: MANAGERS, write: true },
  'tasks.reschedule': { fn: tasksReschedule_, roles: MANAGERS, write: true },
  'tasks.cancel': { fn: tasksCancel_, roles: MANAGERS, write: true },
  'tasks.delete': { fn: tasksDelete_, roles: [ROLES.ADMIN], write: true },

  'reports.submit': { fn: reportsSubmit_, write: true },
  'reports.list': { fn: reportsList_ },

  'issues.list': { fn: issuesList_ },
  'issues.create': { fn: issuesCreate_, write: true },
  'issues.update': { fn: issuesUpdate_, write: true },

  'files.upload': { fn: filesUpload_, write: true },

  'notifications.list': { fn: notificationsList_ },
  'notifications.markRead': { fn: notificationsMarkRead_, write: true },
  'notifications.markAllRead': { fn: notificationsMarkAllRead_, write: true },
  'notifications.delete': { fn: notificationsDelete_, write: true },
  'notifications.send': { fn: notificationsSend_, roles: MANAGERS, write: true },

  'attendance.today': { fn: attendanceToday_ },
  'attendance.history': { fn: attendanceHistory_ },
  'attendance.list': { fn: attendanceList_, roles: MANAGERS },
  'attendance.checkIn': { fn: attendanceCheckIn_, write: true },
  'attendance.checkOut': { fn: attendanceCheckOut_, write: true },
  'attendance.update': { fn: attendanceUpdate_, write: true },
  'attendance.delete': { fn: attendanceDelete_, write: true },

  'locationLogs.create': { fn: locationLogsCreate_, write: true },
  'locationLogs.list': { fn: locationLogsList_ },
  'locationLogs.live': { fn: locationLogsLive_, roles: MANAGERS },
  'locationLogs.update': { fn: locationLogsUpdate_, write: true },
  'locationLogs.delete': { fn: locationLogsDelete_, write: true },

  'settings.get': { fn: settingsGet_ },
  'settings.update': { fn: settingsUpdate_, roles: [ROLES.ADMIN], write: true },

  'dashboard.summary': { fn: dashboardSummary_, roles: MANAGERS },
  'system.runSweep': { fn: () => runSweep_(), roles: [ROLES.ADMIN], write: true },
  };
  return _routes;
}

function doPost(e) {
  let req;
  try {
    req = JSON.parse((e && e.postData && e.postData.contents) || '{}');
  } catch (err) {
    return reply_({ ok: false, error: 'Permintaan tidak sah.' });
  }
  return reply_(handle_(req));
}

// API calls are POST only: a GET "?payload=" would put the login token in the URL,
// where it ends up in browser history and server logs.
function doGet(e) {
  const p = (e && e.parameter) || {};
  if (p.health) return reply_({ ok: true, data: { service: 'e-PANTAU MDJ', time: nowIso_() } });
  return HtmlService.createTemplateFromFile('Index')
    .evaluate()
    .setTitle('e-PANTAU MDJ')
    .addMetaTag('viewport', 'width=device-width, initial-scale=1')
    .setXFrameOptionsMode(HtmlService.XFrameOptionsMode.DEFAULT);
}

/** Entry point for the HTML dashboard: google.script.run.api({action, token, params}). */
function api(req) {
  if (!req || typeof req !== 'object') return { ok: false, error: 'Permintaan tidak sah.' };
  return handle_(req);
}

/** Used by Index.html scriptlets to pull in Styles.html / App.html. */
function include_(filename) {
  return HtmlService.createHtmlOutputFromFile(filename).getContent();
}

// Retried writes: the app sends the same random requestId on every retry of one action.
// A successful write's answer is kept for 6 hours and returned again instead of repeating
// the write (no duplicate issues, uploads or logs after a dropped connection).
// auth.login is never cached because its answer contains a session token.
const IDEMPOTENCY_TTL_SECONDS = 21600;
const SLOW_REQUEST_MS = 5000;

function idempotencyKey_(req, route) {
  if (!route.write || !req.requestId || req.action === 'auth.login') return null;
  const rid = String(req.requestId).substring(0, 64);
  if (!/^[A-Za-z0-9_-]{8,64}$/.test(rid)) return null;
  return route.public ? 'rq:p:' + req.action + ':' + rid : 'rq:' + String(req.token).substring(0, 72) + ':' + rid;
}

function handle_(req) {
  const started = Date.now();
  const route = routes_()[req.action];
  if (!route) return { ok: false, error: 'Tindakan tidak dikenali: ' + req.action };
  let lock = null;
  let result;
  try {
    const user = route.public ? null : requireUser_(req.token);
    if (route.roles && route.roles.indexOf(user.role) === -1) {
      throw new Error('Anda tidak mempunyai kebenaran untuk tindakan ini.');
    }
    if (route.write) {
      lock = LockService.getScriptLock();
      lock.waitLock(30000);
    }
    const idemKey = idempotencyKey_(req, route);
    const cached = idemKey ? CacheService.getScriptCache().get(idemKey) : null;
    if (cached) {
      result = JSON.parse(cached);
      result.replayed = true;
      return result;
    }
    const data = route.fn(req.params || {}, user, req);
    result = { ok: true, data: data === undefined ? null : data };
    if (idemKey) {
      const text = JSON.stringify(result);
      if (text.length < 90000) CacheService.getScriptCache().put(idemKey, text, IDEMPOTENCY_TTL_SECONDS);
    }
    return result;
  } catch (err) {
    console.error(req.action, err && err.stack);
    result = { ok: false, error: (err && err.message) || String(err), code: err && err.code };
    return result;
  } finally {
    if (lock) lock.releaseLock();
    // One line per request: Apps Script editor > Executions (or Cloud Logging) shows these.
    const ms = Date.now() - started;
    const line = JSON.stringify({ action: req.action, ms: ms, ok: !!(result && result.ok) });
    if (ms > SLOW_REQUEST_MS) console.warn('LAMBAT ' + line);
    else console.log(line);
  }
}

function reply_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}

function fail_(message, code) {
  const err = new Error(message);
  if (code) err.code = code;
  throw err;
}

function required_(params, keys) {
  keys.forEach((k) => {
    if (params[k] === undefined || params[k] === null || params[k] === '') {
      fail_('Medan "' + k + '" diperlukan.');
    }
  });
}

// Fixed-window counter in the script cache, used for rate limits.
// Returns the count after bumping.
function bumpCounter_(key, windowMs) {
  const cache = CacheService.getScriptCache();
  const now = Date.now();
  let c = readCounter_(key);
  if (!c) c = { n: 0, until: now + windowMs };
  c.n++;
  cache.put(key, JSON.stringify(c), Math.min(21600, Math.max(1, Math.ceil((c.until - now) / 1000))));
  return c.n;
}

function counterValue_(key) {
  const c = readCounter_(key);
  return c ? c.n : 0;
}

function readCounter_(key) {
  let c = null;
  try {
    c = JSON.parse(CacheService.getScriptCache().get(key) || 'null');
  } catch (e) {
    c = null;
  }
  return c && c.until > Date.now() ? c : null;
}

function pick_(obj, keys) {
  const out = {};
  keys.forEach((k) => {
    if (obj[k] !== undefined) out[k] = obj[k];
  });
  return out;
}
