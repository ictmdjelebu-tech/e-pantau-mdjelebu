// e-PANTAU MDJ - General API handlers (users, units, sites, files, notifications,
// attendance, location logs, settings)

// ---------- settings ----------

function getSettings_() {
  const out = Object.assign({}, DEFAULT_SETTINGS);
  db_('settings').all().forEach((row) => {
    if (row.id in DEFAULT_SETTINGS && row.value !== null) out[row.id] = row.value;
  });
  return out;
}

function settingsGet_() {
  return getSettings_();
}

function settingsUpdate_(p) {
  const t = db_('settings');
  Object.keys(p).forEach((key) => {
    if (!(key in DEFAULT_SETTINGS)) return;
    if (t.get(key)) t.update(key, { value: p[key] });
    else t.insert({ id: key, value: p[key] });
  });
  return getSettings_();
}

// ---------- users ----------

const USER_EDITABLE_BY_SELF = ['name', 'phoneNumber', 'photoUrl', 'designation'];
const USER_EDITABLE_BY_ADMIN = ['email', 'name', 'phoneNumber', 'role', 'unitId', 'employeeId', 'designation', 'photoUrl', 'isActive'];

// Officers see colleagues' names and roles only: phone numbers, e-mail and last GPS
// position are for managers (and for the user's own record).
const COLLEAGUE_FIELDS = ['id', 'name', 'role', 'unitId', 'designation', 'photoUrl', 'isActive'];

function userFor_(viewer, u) {
  if (!u) return null;
  if (isManager_(viewer) || viewer.id === u.id) return publicUser_(u);
  return pick_(u, COLLEAGUE_FIELDS);
}

function usersList_(p, user) {
  let rows = db_('users').all();
  if (!seesAllUnits_(user)) rows = rows.filter((u) => u.unitId && u.unitId === user.unitId);
  if (p.unitId) rows = rows.filter((u) => u.unitId === p.unitId);
  if (p.role) rows = rows.filter((u) => u.role === p.role);
  if (p.activeOnly) rows = rows.filter((u) => u.isActive);
  return rows.map((u) => userFor_(user, u)).sort((a, b) => String(a.name).localeCompare(String(b.name)));
}

function usersGet_(p, user) {
  const u = db_('users').get(p.id);
  if (!u) return null;
  if (!seesAllUnits_(user) && u.unitId !== user.unitId && u.id !== user.id) fail_('Tiada akses.');
  return userFor_(user, u);
}

function usersCreate_(p) {
  required_(p, ['email', 'name', 'role', 'password']);
  if (Object.values(ROLES).indexOf(p.role) === -1) fail_('Peranan tidak sah.');
  const email = normaliseEmail_(p.email);
  if (db_('users').find((u) => normaliseEmail_(u.email) === email)) fail_('E-mel ini telah didaftarkan.');
  if (p.photoUrl) assertPhotoUrl_(p.photoUrl);
  const rec = Object.assign(pick_(p, USER_EDITABLE_BY_ADMIN), setPasswordFields_(p.password, email), {
    email: email,
    isActive: p.isActive === undefined ? true : !!p.isActive,
    mustChangePassword: true,
  });
  return publicUser_(db_('users').insert(rec));
}

function usersUpdate_(p, user) {
  required_(p, ['id']);
  const target = db_('users').get(p.id);
  if (!target) fail_('Pengguna tidak dijumpai.');
  let patch;
  if (user.role === ROLES.ADMIN) {
    patch = pick_(p, USER_EDITABLE_BY_ADMIN);
    if (patch.email) patch.email = normaliseEmail_(patch.email);
    if (patch.role && Object.values(ROLES).indexOf(patch.role) === -1) fail_('Peranan tidak sah.');
  } else if (user.id === p.id) {
    patch = pick_(p, USER_EDITABLE_BY_SELF);
  } else {
    fail_('Anda hanya boleh mengemas kini profil anda sendiri.');
  }
  if (patch.photoUrl) assertPhotoUrl_(patch.photoUrl);
  const updated = db_('users').update(p.id, patch);
  if (patch.isActive === false) removeUserSessions_(p.id);
  return publicUser_(updated);
}

// Passwords are reset by the user with "Lupa kata laluan" (auth.requestReset /
// auth.confirmReset). There is deliberately no admin reset.

// Users are deactivated rather than deleted so their reports and history stay intact.
function usersDelete_(p, user) {
  required_(p, ['id']);
  if (p.id === user.id) fail_('Anda tidak boleh memadam akaun anda sendiri.');
  db_('users').update(p.id, { isActive: false });
  removeUserSessions_(p.id);
  return true;
}

function usersUpdateLocation_(p, user) {
  db_('users').update(user.id, { lastLocation: p.lastLocation || null });
  return true;
}

function usersByRole_(role, unitId) {
  return db_('users').where((u) => u.isActive && u.role === role && (!unitId || u.unitId === unitId));
}

// ---------- units (Jabatan) ----------

function unitsList_(p) {
  const users = db_('users').all();
  return db_('units')
    .where((u) => p.includeInactive || u.isActive)
    .map((u) =>
      Object.assign({}, u, {
        officerCount: users.filter((x) => x.isActive && x.unitId === u.id && x.role === ROLES.OFFICER).length,
      })
    )
    .sort((a, b) => String(a.name).localeCompare(String(b.name)));
}

function unitsGet_(p) {
  return unitsList_({ includeInactive: true }).find((u) => u.id === p.id) || null;
}

function unitsSave_(p) {
  required_(p, ['name']);
  const fields = pick_(p, ['name', 'code', 'description', 'headOfUnitId', 'location', 'isActive']);
  if (!fields.code) fields.code = String(p.name).replace(/[^A-Za-z]/g, '').substring(0, 3).toUpperCase();
  if (p.id && db_('units').get(p.id)) return db_('units').update(p.id, fields);
  if (fields.isActive === undefined) fields.isActive = true;
  return db_('units').insert(fields);
}

function unitsDelete_(p) {
  required_(p, ['id']);
  return db_('units').update(p.id, { isActive: false });
}

// ---------- sites (Lokasi pemantauan) ----------

function sitesList_(p, user) {
  let rows = db_('sites').where((s) => p.includeInactive || s.isActive);
  if (p.unitId) rows = rows.filter((s) => s.unitId === p.unitId);
  else if (user.role === ROLES.HOU) rows = rows.filter((s) => s.unitId === user.unitId);
  return rows.sort((a, b) => String(a.name).localeCompare(String(b.name)));
}

function sitesSave_(p, user) {
  required_(p, ['name', 'unitId']);
  assertManageUnit_(user, p.unitId);
  const fields = pick_(p, ['name', 'category', 'address', 'latitude', 'longitude', 'radiusMeters', 'unitId', 'notes', 'isActive']);
  if (!fields.radiusMeters) fields.radiusMeters = getSettings_().defaultSiteRadiusMeters;
  if (p.id) {
    const existing = db_('sites').get(p.id);
    if (!existing) fail_('Lokasi tidak dijumpai.');
    assertManageUnit_(user, existing.unitId);
    return db_('sites').update(p.id, fields);
  }
  if (fields.isActive === undefined) fields.isActive = true;
  return db_('sites').insert(fields);
}

function sitesDelete_(p, user) {
  const site = db_('sites').get(p.id);
  if (!site) fail_('Lokasi tidak dijumpai.');
  assertManageUnit_(user, site.unitId);
  return db_('sites').update(p.id, { isActive: false });
}

// ---------- files (Google Drive) ----------

function photoFolder_() {
  const props = PropertiesService.getScriptProperties();
  let rootId = props.getProperty('PHOTO_FOLDER_ID');
  let root;
  try {
    root = rootId ? DriveApp.getFolderById(rootId) : null;
  } catch (e) {
    root = null;
  }
  if (!root) {
    root = DriveApp.createFolder('e-PANTAU MDJ - Gambar');
    props.setProperty('PHOTO_FOLDER_ID', root.getId());
  }
  const month = Utilities.formatDate(new Date(), TZ, 'yyyy-MM');
  const it = root.getFoldersByName(month);
  return it.hasNext() ? it.next() : root.createFolder(month);
}

// ---------- photo uploads ----------
//
// Files are shared "anyone with the link", so only real images are accepted. The type is
// read from the file's first bytes (the client's mimeType and file name are ignored),
// and the server chooses the file name.

const MAX_PHOTO_BYTES = 5 * 1024 * 1024;
const PHOTO_URL_PATTERN = /^https:\/\/drive\.google\.com\/thumbnail\?id=[A-Za-z0-9_-]+&sz=w\d{2,4}$/;
let _photoSeq = 0;

function imageType_(bytes) {
  const b = (i) => (bytes[i] === undefined ? -1 : bytes[i] & 0xff); // Apps Script bytes are signed
  if (b(0) === 0xff && b(1) === 0xd8 && b(2) === 0xff) return { mime: 'image/jpeg', ext: 'jpg' };
  if ([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a].every((v, i) => b(i) === v)) return { mime: 'image/png', ext: 'png' };
  const ascii = (from, to) => String.fromCharCode.apply(null, [].slice.call(bytes, from, to).map((x) => x & 0xff));
  if (bytes.length > 12 && ascii(0, 4) === 'RIFF' && ascii(8, 12) === 'WEBP') return { mime: 'image/webp', ext: 'webp' };
  return null;
}

function decodePhoto_(photo) {
  let b64 = String(photo.base64 || '').trim();
  const dataUrl = b64.match(/^data:[^;,]*;base64,/);
  if (dataUrl) b64 = b64.substring(dataUrl[0].length);
  if (b64.length * 0.75 > MAX_PHOTO_BYTES + 4) fail_('Saiz gambar melebihi 5 MB. Sila ambil gambar dengan resolusi lebih rendah.');
  let bytes;
  try {
    bytes = Utilities.base64Decode(b64);
  } catch (e) {
    fail_('Fail gambar tidak sah.');
  }
  if (!bytes || !bytes.length) fail_('Fail gambar kosong.');
  if (bytes.length > MAX_PHOTO_BYTES) fail_('Saiz gambar melebihi 5 MB. Sila ambil gambar dengan resolusi lebih rendah.');
  const type = imageType_(bytes);
  if (!type) fail_('Hanya gambar JPEG, PNG atau WebP dibenarkan.');
  return { bytes: bytes, type: type };
}

// photo = { base64 } -> public image URL
function saveBase64Photo_(photo, prefix) {
  if (!photo || !photo.base64) return null;
  const img = decodePhoto_(photo);
  const safePrefix = String(prefix || 'GAMBAR').replace(/[^A-Za-z0-9_-]/g, '').substring(0, 40) || 'GAMBAR';
  const name = safePrefix + '_' + Utilities.formatDate(new Date(), TZ, 'yyyyMMdd_HHmmss') + '_' + ++_photoSeq + '.' + img.type.ext;
  const blob = Utilities.newBlob(img.bytes, img.type.mime, name);
  const file = photoFolder_().createFile(blob);
  file.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);
  return 'https://drive.google.com/thumbnail?id=' + file.getId() + '&sz=w1600';
}

/** Photo links in records must be ones this system produced (no outside or javascript: links). */
function assertPhotoUrl_(url) {
  if (!PHOTO_URL_PATTERN.test(String(url))) fail_('Pautan gambar tidak sah. Sila muat naik gambar semula.');
  return String(url);
}

function photoUrlOrNull_(url) {
  return url ? assertPhotoUrl_(url) : null;
}

function filesUpload_(p, user) {
  required_(p, ['base64']);
  return { url: saveBase64Photo_(p, p.prefix || user.id) };
}

// ---------- notifications ----------

// opts.email = true also sends the notice by e-mail (for events that happen a few times a
// day: new/changed directives, reassignment, issues). High-volume notices (2-hour
// reminders) stay in-app and are covered by the 07:00 daily digest e-mail.
function notify_(userId, title, body, type, relatedId, opts) {
  if (!userId) return null;
  if (opts && opts.email) emailNotice_(db_('users').get(userId), title, body);
  return db_('notifications').insert({
    userId: userId,
    title: title,
    body: body,
    type: type || 'announcement',
    relatedId: relatedId || null,
    isRead: false,
    sentVia: 'inApp',
  });
}

function notifyMany_(userIds, title, body, type, relatedId, opts) {
  const unique = userIds.filter((id, i) => id && userIds.indexOf(id) === i);
  if (opts && opts.email) unique.forEach((id) => emailNotice_(db_('users').get(id), title, body));
  return db_('notifications').insertMany(
    unique.map((id) => ({ userId: id, title: title, body: body, type: type, relatedId: relatedId || null, isRead: false, sentVia: 'inApp' }))
  );
}

function notifyRole_(role, unitId, title, body, type, relatedId, opts) {
  notifyMany_(usersByRole_(role, unitId).map((u) => u.id), title, body, type, relatedId, opts);
}

function notificationsList_(p, user) {
  const limit = p.limit || 50;
  return db_('notifications')
    .where((n) => n.userId === user.id)
    .sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt)))
    .slice(0, limit);
}

function ownNotification_(id, user) {
  const n = db_('notifications').get(id);
  if (!n || n.userId !== user.id) fail_('Notifikasi tidak dijumpai.');
  return n;
}

function notificationsMarkRead_(p, user) {
  ownNotification_(p.id, user);
  db_('notifications').update(p.id, { isRead: true, readAt: nowIso_() });
  return true;
}

function notificationsMarkAllRead_(p, user) {
  const now = nowIso_();
  const patches = {};
  db_('notifications')
    .where((n) => n.userId === user.id && !n.isRead)
    .forEach((n) => (patches[n.id] = { isRead: true, readAt: now }));
  db_('notifications').updateMany(patches);
  return true;
}

function notificationsDelete_(p, user) {
  ownNotification_(p.id, user);
  db_('notifications').remove(p.id);
  return true;
}

function notificationsSend_(p, user) {
  required_(p, ['userIds', 'title', 'body']);
  notifyMany_(p.userIds, p.title, p.body, p.type || 'announcement', p.relatedId);
  return true;
}

// ---------- attendance (Kehadiran) ----------

function attendanceToday_(p, user) {
  const date = p.date || todayYmd_();
  return db_('attendance').find((a) => a.userId === user.id && a.date === date);
}

function attendanceHistory_(p, user) {
  return db_('attendance')
    .where((a) => a.userId === user.id)
    .sort((a, b) => String(b.date).localeCompare(String(a.date)))
    .slice(0, p.limit || 100);
}

function attendanceList_(p, user) {
  let rows = db_('attendance').all();
  const unitId = user.role === ROLES.HOU ? user.unitId : p.unitId;
  if (unitId) rows = rows.filter((a) => a.unitId === unitId);
  if (p.date) rows = rows.filter((a) => a.date === p.date);
  if (p.from) rows = rows.filter((a) => a.date >= p.from);
  if (p.to) rows = rows.filter((a) => a.date <= p.to);
  return rows.sort((a, b) => String(b.date).localeCompare(String(a.date)));
}

function geoPoint_(p) {
  required_(p, ['latitude', 'longitude']);
  if (p.isMocked && !getSettings_().allowMockLocations) fail_('Lokasi palsu (mock GPS) dikesan. Sila matikan aplikasi lokasi palsu.');
  return {
    time: nowIso_(),
    latitude: Number(p.latitude),
    longitude: Number(p.longitude),
    address: p.address || '',
    isMocked: !!p.isMocked,
    photoUrl: photoUrlOrNull_(p.photoUrl),
  };
}

function attendanceCheckIn_(p, user) {
  const today = todayYmd_();
  const existing = attendanceToday_({}, user);
  if (existing && existing.checkIn && !existing.checkOut) fail_('Anda telah daftar masuk hari ini.');
  const point = geoPoint_(p);
  const settings = getSettings_();
  const lateAfter = localDateTime_(today, settings.workStartTime);
  lateAfter.setMinutes(lateAfter.getMinutes() + Number(settings.gracePeriodMinutes || 0));
  const rec = db_('attendance').insert({
    userId: user.id,
    userName: user.name,
    unitId: user.unitId || '',
    date: today,
    checkIn: point,
    status: 'present',
    notes: p.notes || null,
    isLate: new Date() > lateAfter,
  });
  db_('locationLogs').insert({
    userId: user.id, userName: user.name, unitId: user.unitId || '', timestamp: point.time,
    latitude: point.latitude, longitude: point.longitude, address: point.address,
    status: 'Daftar Masuk', activityTitle: 'Daftar Masuk', activityDescription: 'Daftar masuk di ' + point.address,
    isMocked: point.isMocked, editHistory: [], sharedWith: [],
  });
  db_('users').update(user.id, { lastLocation: { latitude: point.latitude, longitude: point.longitude, address: point.address, timestamp: point.time, isMocked: point.isMocked } });
  if (user.role === ROLES.HOU) notifyRole_(ROLES.ADMIN, null, 'Ketua Jabatan Daftar Masuk', user.name + ' telah daftar masuk', 'officerCheckIn', rec.id);
  return rec;
}

function attendanceCheckOut_(p, user) {
  const existing = attendanceToday_({}, user);
  if (!existing) fail_('Tiada rekod daftar masuk untuk hari ini.');
  if (existing.checkOut) fail_('Anda telah daftar keluar hari ini.');
  const point = geoPoint_(p);
  const hours = (new Date(point.time) - new Date(existing.checkIn.time)) / 3600000;
  return db_('attendance').update(existing.id, {
    checkOut: point,
    totalHours: Math.round(hours * 100) / 100,
    notes: p.notes || existing.notes,
  });
}

function withinEditWindow_(createdAt) {
  return (Date.now() - new Date(createdAt).getTime()) / 3600000 < getSettings_().editWindowHours;
}

function attendanceUpdate_(p, user) {
  const rec = db_('attendance').get(p.id);
  if (!rec || rec.userId !== user.id) fail_('Rekod tidak dijumpai.');
  if (!withinEditWindow_(rec.createdAt)) fail_('Tempoh suntingan telah tamat.');
  return db_('attendance').update(p.id, pick_(p, ['checkIn', 'checkOut', 'notes', 'status']));
}

function attendanceDelete_(p, user) {
  const rec = db_('attendance').get(p.id);
  if (!rec || (rec.userId !== user.id && user.role !== ROLES.ADMIN)) fail_('Rekod tidak dijumpai.');
  if (user.role !== ROLES.ADMIN && !withinEditWindow_(rec.createdAt)) fail_('Tempoh suntingan telah tamat.');
  db_('attendance').remove(p.id);
  return true;
}

// ---------- location logs (Log lokasi) ----------

function locationLogsCreate_(p, user) {
  required_(p, ['latitude', 'longitude', 'status', 'activityTitle']);
  if (p.isMocked && !getSettings_().allowMockLocations) fail_('Lokasi palsu (mock GPS) dikesan.');
  const now = nowIso_();
  const rec = db_('locationLogs').insert({
    userId: user.id,
    userName: user.name,
    unitId: user.unitId || '',
    timestamp: now,
    latitude: Number(p.latitude),
    longitude: Number(p.longitude),
    address: p.address || '',
    status: p.status,
    customStatus: p.customStatus || null,
    activityTitle: p.activityTitle,
    activityDescription: p.activityDescription || '',
    photoUrl: photoUrlOrNull_(p.photoUrl),
    isMocked: !!p.isMocked,
    isEdited: false,
    editHistory: [],
    sharedWith: p.sharedWith || [],
  });
  db_('users').update(user.id, { lastLocation: { latitude: rec.latitude, longitude: rec.longitude, address: rec.address, timestamp: now, isMocked: rec.isMocked } });
  return rec;
}

function locationLogsList_(p, user) {
  let rows = db_('locationLogs').all();
  if (p.userId && p.userId !== user.id) {
    const target = db_('users').get(p.userId);
    if (!target || !canManageUnit_(user, target.unitId)) fail_('Tiada akses.');
    rows = rows.filter((l) => l.userId === p.userId);
  } else if (p.unitId) {
    assertManageUnit_(user, p.unitId);
    rows = rows.filter((l) => l.unitId === p.unitId);
  } else if (p.all && seesAllUnits_(user)) {
    // all units
  } else {
    rows = rows.filter((l) => l.userId === user.id);
  }
  if (p.since) rows = rows.filter((l) => l.timestamp >= p.since);
  return rows.sort((a, b) => String(b.timestamp).localeCompare(String(a.timestamp))).slice(0, p.limit || 100);
}

// Most recent log per user in the last 24 hours.
function locationLogsLive_(p, user) {
  const since = new Date(Date.now() - 86400000).toISOString();
  const unitId = user.role === ROLES.HOU ? user.unitId : p.unitId;
  const latest = {};
  db_('locationLogs')
    .where((l) => l.timestamp >= since && (!unitId || l.unitId === unitId))
    .forEach((l) => {
      if (!latest[l.userId] || l.timestamp > latest[l.userId].timestamp) latest[l.userId] = l;
    });
  return latest;
}

function locationLogsUpdate_(p, user) {
  const rec = db_('locationLogs').get(p.id);
  if (!rec || rec.userId !== user.id) fail_('Rekod tidak dijumpai.');
  if (!withinEditWindow_(rec.createdAt)) fail_('Tempoh suntingan telah tamat.');
  const patch = pick_(p, ['status', 'customStatus', 'activityTitle', 'activityDescription']);
  patch.isEdited = true;
  patch.editHistory = (rec.editHistory || []).concat([{ editedAt: nowIso_(), editedBy: user.id, changes: 'Kemas kini butiran aktiviti' }]);
  return db_('locationLogs').update(p.id, patch);
}

function locationLogsDelete_(p, user) {
  const rec = db_('locationLogs').get(p.id);
  if (!rec || rec.userId !== user.id) fail_('Rekod tidak dijumpai.');
  if (!withinEditWindow_(rec.createdAt)) fail_('Tempoh suntingan telah tamat.');
  db_('locationLogs').remove(p.id);
  return true;
}
