// e-PANTAU MDJ - Authentication and access scope

const HASH_ROUNDS = 300;

// Rate limits (the web app is open to anonymous callers).
const LOGIN_MAX_FAILS = 5; // wrong passwords per e-mail ...
const LOGIN_LOCK_MS = 15 * 60000; // ... within 15 minutes locks that e-mail for the rest of the window
const REGISTER_MAX_PER_HOUR = 10; // self-registrations across the whole system

function hashPassword_(password, salt) {
  let h = salt + ':' + password;
  for (let i = 0; i < HASH_ROUNDS; i++) {
    const bytes = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, h + salt, Utilities.Charset.UTF_8);
    h = bytes.map((b) => ('0' + (b & 0xff).toString(16)).slice(-2)).join('');
  }
  return h;
}

// ---------- password rules ----------

const PASSWORD_MIN = 8;
// Lower-case. Short list of the passwords people try first; length/letter/digit rules cover the rest.
const COMMON_PASSWORDS = [
  '12345678', '123456789', '1234567890', '87654321', '12341234', '11223344', 'password', 'password1',
  'password12', 'password123', 'passw0rd', 'p@ssw0rd', 'p@ssword1', 'qwerty123', 'qwerty12', 'abc12345',
  'abcd1234', 'asdf1234', 'zxcv1234', 'iloveyou1', 'admin123', 'admin1234', 'welcome1', 'welcome123',
  'malaysia1', 'malaysia123', 'majlis123', 'jelebu123', 'mdj12345', 'epantau1', 'epantau123', 'sayang123',
];

function validatePassword_(password, email) {
  const pw = String(password || '');
  if (pw.length < PASSWORD_MIN) fail_('Kata laluan mestilah sekurang-kurangnya ' + PASSWORD_MIN + ' aksara.');
  if (pw.length > 128) fail_('Kata laluan terlalu panjang (maksimum 128 aksara).');
  if (!/[A-Za-z]/.test(pw) || !/[0-9]/.test(pw)) fail_('Kata laluan mesti mengandungi huruf dan nombor.');
  const lower = pw.toLowerCase();
  const local = normaliseEmail_(email).split('@')[0];
  if (COMMON_PASSWORDS.indexOf(lower) !== -1 || /^(.)\1+$/.test(pw) || (local && lower.indexOf(local) !== -1 && local.length >= 4)) {
    fail_('Kata laluan ini terlalu mudah diteka. Sila pilih kata laluan lain.');
  }
}

function setPasswordFields_(password, email) {
  validatePassword_(password, email);
  const salt = newId_();
  return { salt: salt, passwordHash: hashPassword_(String(password), salt) };
}

function publicUser_(u) {
  if (!u) return null;
  const out = Object.assign({}, u);
  delete out.passwordHash;
  delete out.salt;
  return out;
}

function normaliseEmail_(email) {
  return String(email || '').trim().toLowerCase();
}

function authLogin_(p) {
  required_(p, ['email', 'password']);
  const email = normaliseEmail_(p.email);
  const failKey = 'lf:' + email;
  if (counterValue_(failKey) >= LOGIN_MAX_FAILS) {
    fail_('Terlalu banyak cubaan log masuk yang gagal. Sila cuba lagi selepas 15 minit.');
  }
  const user = db_('users').find((u) => normaliseEmail_(u.email) === email);
  if (!user || hashPassword_(String(p.password), user.salt || '') !== user.passwordHash) {
    bumpCounter_(failKey, LOGIN_LOCK_MS);
    fail_('E-mel atau kata laluan tidak sah.');
  }
  CacheService.getScriptCache().remove(failKey);
  if (!user.isActive) fail_('Akaun ini belum diaktifkan atau telah dinyahaktifkan. Sila hubungi pentadbir.');

  const settings = getSettings_();
  const token = Utilities.getUuid() + Utilities.getUuid();
  const expires = new Date(Date.now() + settings.sessionDays * 86400000);
  db_('sessions').insert({ id: token, userId: user.id, expiresAt: expires.toISOString() });
  CacheService.getScriptCache().put('s:' + token, user.id, 21600);
  return { token: token, user: publicUser_(user) };
}

// Self-registration creates an inactive officer account that an admin must activate.
function authRegister_(p) {
  required_(p, ['email', 'password', 'name']);
  if (counterValue_('reg') >= REGISTER_MAX_PER_HOUR) {
    fail_('Terlalu banyak pendaftaran baharu. Sila cuba lagi dalam masa sejam atau hubungi pentadbir.');
  }
  const email = normaliseEmail_(p.email);
  if (db_('users').find((u) => normaliseEmail_(u.email) === email)) fail_('E-mel ini telah didaftarkan.');
  const rec = Object.assign(
    {
      email: email,
      name: String(p.name).trim(),
      phoneNumber: p.phoneNumber || null,
      employeeId: p.employeeId || null,
      designation: p.designation || null,
      unitId: p.unitId || null,
      role: ROLES.OFFICER,
      isActive: false,
    },
    setPasswordFields_(p.password, email)
  );
  db_('users').insert(rec);
  bumpCounter_('reg', 3600000);
  notifyRole_(ROLES.ADMIN, null, 'Pendaftaran Baharu', rec.name + ' (' + email + ') memohon akaun e-PANTAU.', 'announcement', null, { email: true });
  return { pending: true };
}

function authLogout_(p, user, req) {
  const token = req.token;
  CacheService.getScriptCache().remove('s:' + token);
  if (db_('sessions').get(token)) db_('sessions').remove(token);
  return true;
}

// Other devices are signed out; this one stays signed in. The user gets an e-mail notice
// so a change they did not make is noticed (it proves nothing new: the current password
// was already required).
function authChangePassword_(p, user, req) {
  required_(p, ['currentPassword', 'newPassword']);
  if (hashPassword_(String(p.currentPassword), user.salt || '') !== user.passwordHash) {
    fail_('Kata laluan semasa tidak betul.');
  }
  if (String(p.newPassword) === String(p.currentPassword)) fail_('Kata laluan baharu mesti berbeza daripada kata laluan semasa.');
  db_('users').update(user.id, Object.assign(setPasswordFields_(p.newPassword, user.email), { mustChangePassword: false }));
  removeUserSessions_(user.id, req && req.token);
  passwordChangedEmail_(user);
  return true;
}

function passwordChangedEmail_(user) {
  sendMail_(
    user.email,
    'Kata laluan anda telah ditukar',
    greeting_(user) +
      '<p>Kata laluan akaun e-PANTAU anda telah ditukar pada ' + formatMy_(nowIso_()) + '. ' +
      'Semua peranti lain telah dilog keluar.</p>' +
      '<p>Jika anda <b>tidak</b> membuat perubahan ini, gunakan pilihan <i>Lupa kata laluan</i> ' +
      'di skrin log masuk dengan segera dan maklumkan Pentadbir Sistem.</p>',
    { critical: true }
  );
}

// ---------- forgot password (self-service, 6-digit code by e-mail) ----------

const RESET_CODE_MINUTES = 15;
const RESET_MAX_TRIES = 5; // wrong codes before the code is cancelled
const RESET_MAX_PER_HOUR = 3; // codes per e-mail address per hour
const RESET_MAX_PER_HOUR_ALL = 30; // codes for the whole system per hour

// The answer is the same whether or not the e-mail is registered, so the form
// cannot be used to find out who has an account.
function authRequestReset_(p) {
  required_(p, ['email']);
  const email = normaliseEmail_(p.email);
  const answer = { sent: true, minutes: RESET_CODE_MINUTES };
  if (bumpCounter_('rr:' + email, 3600000) > RESET_MAX_PER_HOUR) return answer;
  if (bumpCounter_('rr:*', 3600000) > RESET_MAX_PER_HOUR_ALL) return answer;
  const user = db_('users').find((u) => normaliseEmail_(u.email) === email);
  if (!user || !user.isActive) return answer;

  // UUIDs come from a secure random source; Math.random() does not.
  const code = ('000000' + (parseInt(Utilities.getUuid().replace(/-/g, '').substring(0, 12), 16) % 1000000)).slice(-6);
  CacheService.getScriptCache().put(
    'rc:' + email,
    JSON.stringify({ h: hashPassword_(code, user.id), tries: 0, until: Date.now() + RESET_CODE_MINUTES * 60000 }),
    RESET_CODE_MINUTES * 60
  );
  sendMail_(
    user.email,
    'Kod tetapan semula kata laluan',
    greeting_(user) +
      '<p>Kod untuk menetapkan semula kata laluan e-PANTAU anda:</p>' +
      '<p style="font-size:28px;font-weight:bold;letter-spacing:6px;margin:12px 0">' + code + '</p>' +
      '<p>Kod ini sah selama ' + RESET_CODE_MINUTES + ' minit dan hanya boleh digunakan sekali. ' +
      'Jangan kongsi kod ini dengan sesiapa, termasuk kakitangan MDJ.</p>' +
      '<p>Jika anda tidak meminta kod ini, abaikan e-mel ini. Kata laluan anda tidak berubah.</p>',
    { critical: true }
  );
  return answer;
}

function authConfirmReset_(p) {
  required_(p, ['email', 'code', 'newPassword']);
  const email = normaliseEmail_(p.email);
  validatePassword_(p.newPassword, email);
  const invalid = 'Kod tidak sah atau telah tamat tempoh. Sila minta kod baharu.';
  const cache = CacheService.getScriptCache();
  const key = 'rc:' + email;
  let rec = null;
  try {
    rec = JSON.parse(cache.get(key) || 'null');
  } catch (e) {
    rec = null;
  }
  if (!rec || rec.until < Date.now()) fail_(invalid);
  const user = db_('users').find((u) => normaliseEmail_(u.email) === email);
  if (!user || !user.isActive) fail_(invalid);

  if (hashPassword_(String(p.code).trim(), user.id) !== rec.h) {
    rec.tries++;
    if (rec.tries >= RESET_MAX_TRIES) cache.remove(key);
    else cache.put(key, JSON.stringify(rec), Math.max(1, Math.ceil((rec.until - Date.now()) / 1000)));
    fail_(invalid);
  }
  cache.remove(key); // single use
  db_('users').update(user.id, Object.assign(setPasswordFields_(p.newPassword, user.email), { mustChangePassword: false }));
  removeUserSessions_(user.id);
  cache.remove('lf:' + email); // clear any login lockout
  passwordChangedEmail_(user);
  return true;
}

function requireUser_(token) {
  if (!token) fail_('Sesi tamat. Sila log masuk semula.', 'AUTH');
  const cache = CacheService.getScriptCache();
  let userId = cache.get('s:' + token);
  if (!userId) {
    const session = db_('sessions').get(token);
    if (!session || new Date(session.expiresAt) < new Date()) fail_('Sesi tamat. Sila log masuk semula.', 'AUTH');
    userId = session.userId;
    cache.put('s:' + token, userId, 21600);
  }
  const user = db_('users').get(userId);
  if (!user || !user.isActive) fail_('Akaun tidak aktif. Sila hubungi pentadbir.', 'AUTH');
  return user;
}


function removeUserSessions_(userId, keepToken) {
  const cache = CacheService.getScriptCache();
  db_('sessions')
    .where((s) => s.userId === userId && s.id !== keepToken)
    .map((s) => s.id)
    .forEach((id) => {
      cache.remove('s:' + id);
      db_('sessions').remove(id);
    });
}

// ---------- scope helpers ----------

function isManager_(user) {
  return MANAGERS.indexOf(user.role) !== -1;
}

function seesAllUnits_(user) {
  return user.role === ROLES.ADMIN || user.role === ROLES.YDP;
}

function canManageUnit_(user, unitId) {
  if (seesAllUnits_(user)) return true;
  return user.role === ROLES.HOU && !!unitId && user.unitId === unitId;
}

function assertManageUnit_(user, unitId) {
  if (!canManageUnit_(user, unitId)) fail_('Anda hanya boleh mengurus jabatan anda sendiri.');
}
