// e-PANTAU MDJ - One-time setup and maintenance functions.
// Run these from the Apps Script editor (select the function, press Run).

const DEMO_PASSWORD = 'Demo@1234';

// No ambiguous characters (0/O, 1/l/I), so the one-time password is easy to copy from the log.
const TEMP_PASSWORD_CHARS = 'ABCDEFGHJKMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789';

/** Random 10-character one-time password with at least one letter and one digit. */
function newAdminPassword_() {
  for (;;) {
    const hex = (Utilities.getUuid() + Utilities.getUuid()).replace(/-/g, '');
    let pw = '';
    for (let i = 0; i < 20; i += 2) pw += TEMP_PASSWORD_CHARS.charAt(parseInt(hex.substr(i, 2), 16) % TEMP_PASSWORD_CHARS.length);
    if (/[A-Za-z]/.test(pw) && /[0-9]/.test(pw)) return pw;
  }
}

// Functions in this file have public names so they show in the editor's Run menu.
// That also makes them callable from a browser through google.script.run (the web
// app runs as the owner and allows anonymous access), so each one checks that the
// person running it is the script owner.
function assertOwner_() {
  const active = normaliseEmail_(Session.getActiveUser().getEmail());
  const owner = normaliseEmail_(Session.getEffectiveUser().getEmail());
  if (!active || active !== owner) {
    throw new Error('Fungsi ini hanya boleh dijalankan oleh pemilik skrip dari editor Apps Script.');
  }
}

/**
 * 1) Run once after pasting the code. Safe to run again (e.g. after adding columns).
 *    - creates/updates every tab and its header row
 *    - creates the first admin account (your Google e-mail, with a random one-time
 *      password printed in the Execution log; it must be changed at first login)
 *    - creates the Google Drive photo folder
 *    - installs the 15-minute sweep trigger
 */
function setup() {
  assertOwner_();
  const props = PropertiesService.getScriptProperties();
  let ss = SpreadsheetApp.getActiveSpreadsheet();
  if (!ss) {
    const id = props.getProperty('SPREADSHEET_ID');
    ss = id ? SpreadsheetApp.openById(id) : SpreadsheetApp.create('e-PANTAU MDJ - Pangkalan Data');
  }
  props.setProperty('SPREADSHEET_ID', ss.getId());
  ss.setSpreadsheetTimeZone(TZ);
  _ss = ss;

  Object.keys(SCHEMA).forEach((name) => ensureSheet_(ss, SCHEMA[name]));
  const blank = ss.getSheetByName('Sheet1') || ss.getSheetByName('Helaian1');
  if (blank && ss.getSheets().length > 1 && blank.getLastRow() === 0) ss.deleteSheet(blank);

  ensureAdmin_();
  photoFolder_();
  installTriggers();
  console.log('Persediaan selesai. Pangkalan data: ' + ss.getUrl());
}

/** Creates the first admin (the script owner's e-mail, random one-time password) if there is none. */
function ensureAdmin_() {
  if (db_('users').find((u) => u.role === ROLES.ADMIN)) return;
  const adminEmail = normaliseEmail_(Session.getEffectiveUser().getEmail());
  const password = newAdminPassword_();
  db_('users').insert(
    Object.assign(
      { email: adminEmail, name: 'Pentadbir Sistem', role: ROLES.ADMIN, isActive: true, mustChangePassword: true },
      setPasswordFields_(password, adminEmail)
    )
  );
  console.log('Akaun pentadbir dicipta: ' + adminEmail + ' / ' + password + ' (kata laluan sekali guna, wajib ditukar semasa log masuk pertama)');
}

function ensureSheet_(ss, def) {
  let sheet = ss.getSheetByName(def.sheet);
  if (!sheet) sheet = ss.insertSheet(def.sheet);
  const keys = Object.keys(def.cols);
  const lastCol = sheet.getLastColumn();
  const existing = lastCol ? sheet.getRange(1, 1, 1, lastCol).getValues()[0].map(String) : [];
  // Append any missing columns at the end; never reorder existing ones.
  const header = existing.filter((h) => h);
  keys.forEach((k) => {
    if (header.indexOf(k) === -1) header.push(k);
  });
  sheet.getRange(1, 1, 1, header.length).setValues([header]).setFontWeight('bold').setBackground('#f3e5ea');
  sheet.setFrozenRows(1);
  sheet.getRange(1, 1, sheet.getMaxRows(), header.length).setNumberFormat('@');
  return sheet;
}

/** Re-creates the 15-minute trigger that runs sweepTrigger(). */
function installTriggers() {
  assertOwner_();
  ScriptApp.getProjectTriggers()
    .filter((t) => t.getHandlerFunction() === 'sweepTrigger')
    .forEach((t) => ScriptApp.deleteTrigger(t));
  ScriptApp.newTrigger('sweepTrigger').timeBased().everyMinutes(15).create();
}

/** Run manually to test the sweep (task generation, reminders, LEWAT detection). */
function testSweep() {
  assertOwner_();
  console.log(JSON.stringify(runSweep_()));
}

/** Prints the spreadsheet, photo folder and archive links. */
function showLinks() {
  assertOwner_();
  const props = PropertiesService.getScriptProperties().getProperties();
  console.log('Spreadsheet: https://docs.google.com/spreadsheets/d/' + props.SPREADSHEET_ID);
  console.log('Folder gambar: https://drive.google.com/drive/folders/' + props.PHOTO_FOLDER_ID);
  Object.keys(props)
    .filter((k) => k.indexOf('ARCHIVE_ID_') === 0)
    .sort()
    .forEach((k) => console.log('Arkib ' + k.substring(11) + ': https://docs.google.com/spreadsheets/d/' + props[k]));
}

/** Moves location logs and notifications older than 90 days to the archive spreadsheet now (normally daily at 02:00). */
function archiveNow() {
  assertOwner_();
  const lock = LockService.getScriptLock();
  lock.waitLock(60000);
  try {
    console.log(JSON.stringify(archiveOldRows_()));
  } finally {
    lock.releaseLock();
  }
}

/** Sends today's task digest e-mails now (normally automatic at about 07:00). */
function sendDigestNow() {
  assertOwner_();
  console.log('E-mel ringkasan dihantar: ' + sendDailyDigest_());
}

/**
 * 3) Before go-live: deletes ALL test data (seedDemo and anything entered while testing).
 *    Keeps only the settings (Tetapan tab) and the script owner's admin account. Every other
 *    user, department, site, schedule, task, report, issue, notification, attendance and log
 *    row is removed, everyone is signed out, and the photo folder and archive spreadsheets go
 *    to the Drive trash (restorable there for 30 days). Make a copy of the spreadsheet first
 *    (File > Make a copy) if you might need the test data again.
 */
function clearTestData() {
  assertOwner_();
  const lock = LockService.getScriptLock();
  lock.waitLock(60000);
  try {
    console.log('Data ujian dipadam: ' + JSON.stringify(clearTestData_()));
  } finally {
    lock.releaseLock();
  }
}

function clearTestData_() {
  const ownerEmail = normaliseEmail_(Session.getEffectiveUser().getEmail());
  const cache = CacheService.getScriptCache();
  // Cached tokens would otherwise keep working for up to 6 hours after the Sesi rows are gone.
  db_('sessions').all().forEach((s) => cache.remove('s:' + s.id));

  const removed = {};
  Object.keys(SCHEMA)
    .filter((name) => name !== 'settings')
    .forEach((name) => {
      const sheet = ss_().getSheetByName(SCHEMA[name].sheet);
      const lastRow = sheet ? sheet.getLastRow() : 0;
      if (lastRow < 2) {
        removed[name] = 0;
        return;
      }
      const lastCol = sheet.getLastColumn();
      const values = sheet.getRange(1, 1, lastRow, lastCol).getValues();
      const header = values[0].map(String);
      let keep = [];
      if (name === 'users') {
        const roleCol = header.indexOf('role');
        const emailCol = header.indexOf('email');
        keep = values.slice(1).filter((r) => String(r[roleCol]) === ROLES.ADMIN && normaliseEmail_(r[emailCol]) === ownerEmail);
      }
      sheet.getRange(2, 1, lastRow - 1, lastCol).clearContent();
      if (keep.length) {
        const range = sheet.getRange(2, 1, keep.length, lastCol);
        range.setNumberFormat('@');
        range.setValues(keep);
      }
      removed[name] = values.slice(1).filter((r) => r.some((v) => v !== '' && v !== null)).length - keep.length;
    });
  Object.keys(_tables).forEach((k) => delete _tables[k]); // cached rows are stale now

  const props = PropertiesService.getScriptProperties();
  const trash = (key, open) => {
    const id = props.getProperty(key);
    if (!id) return;
    try {
      open(id).setTrashed(true);
    } catch (e) {
      console.warn('Tidak dapat membuang ' + key + ': ' + e);
    }
    props.deleteProperty(key);
  };
  trash('PHOTO_FOLDER_ID', (id) => DriveApp.getFolderById(id)); // a new folder is made on the next upload
  Object.keys(props.getProperties())
    .filter((k) => k.indexOf('ARCHIVE_ID_') === 0)
    .forEach((k) => trash(k, (id) => DriveApp.getFileById(id)));

  ensureAdmin_(); // only creates one if the owner had no admin account
  return removed;
}

/**
 * 2) Optional: sample data for trying the system.
 *    Creates 2 departments, a YDP, 2 heads of department, 3 officers (password Demo@1234),
 *    4 monitoring sites, 4 schedules and one YDP directive.
 */
function seedDemo() {
  assertOwner_();
  if (db_('units').find((u) => u.code === 'JKP')) {
    console.log('Data demo sudah wujud.');
    return;
  }
  const units = db_('units').insertMany([
    { name: 'Jabatan Kesihatan Persekitaran', code: 'JKP', description: 'Kebersihan, tandas awam dan pasar', isActive: true },
    { name: 'Jabatan Kejuruteraan', code: 'JKJ', description: 'Penyelenggaraan, taman dan kemudahan awam', isActive: true },
  ]);
  const [jkp, jkj] = units;
  const mk = (email, name, role, unitId, designation) =>
    Object.assign({ email: email, name: name, role: role, unitId: unitId, designation: designation, isActive: true, mustChangePassword: false }, setPasswordFields_(DEMO_PASSWORD));
  const [, houJkp, houJkj, o1, o2, o3] = db_('users').insertMany([
    mk('ydp@demo.mdj', 'YDP Majlis Daerah Jelebu', ROLES.YDP, null, 'Yang Dipertua'),
    mk('ketua.jkp@demo.mdj', 'Ketua Jabatan Kesihatan', ROLES.HOU, jkp.id, 'Ketua Jabatan'),
    mk('ketua.jkj@demo.mdj', 'Ketua Jabatan Kejuruteraan', ROLES.HOU, jkj.id, 'Ketua Jabatan'),
    mk('ahmad@demo.mdj', 'Ahmad bin Ali', ROLES.OFFICER, jkp.id, 'Penolong Pegawai Kesihatan'),
    mk('siti@demo.mdj', 'Siti binti Hassan', ROLES.OFFICER, jkp.id, 'Pembantu Kesihatan Awam'),
    mk('rahim@demo.mdj', 'Rahim bin Osman', ROLES.OFFICER, jkj.id, 'Juruteknik'),
  ]);
  db_('units').update(jkp.id, { headOfUnitId: houJkp.id });
  db_('units').update(jkj.id, { headOfUnitId: houJkj.id });

  const sites = db_('sites').insertMany([
    { name: 'Tandas Awam Kuala Klawang', category: 'Tandas Awam', address: 'Pekan Kuala Klawang, Jelebu', latitude: 2.9406, longitude: 102.0706, radiusMeters: 200, unitId: jkp.id, isActive: true },
    { name: 'Pasar Awam Kuala Klawang', category: 'Pasar Awam', address: 'Jalan Besar, Kuala Klawang', latitude: 2.9419, longitude: 102.0712, radiusMeters: 200, unitId: jkp.id, isActive: true },
    { name: 'Taman Rekreasi Jelebu', category: 'Taman Awam', address: 'Kuala Klawang, Jelebu', latitude: 2.9381, longitude: 102.0661, radiusMeters: 300, unitId: jkj.id, isActive: true },
    { name: 'Kompleks Pentadbiran MDJ', category: 'Kawasan Pentadbiran', address: 'Majlis Daerah Jelebu, Kuala Klawang', latitude: 2.9433, longitude: 102.0689, radiusMeters: 250, unitId: jkj.id, isActive: true },
  ]);

  const start = todayYmd_();
  const sched = (title, site, officer, frequency, days, dueTime, category) => ({
    title: title, category: category, siteId: site.id, siteName: site.name, unitId: site.unitId,
    assignedTo: officer.id, assignedToName: officer.name, frequency: frequency, daysOfWeek: days, dayOfMonth: 1,
    dueTime: dueTime, startDate: start, requirePhoto: true, minPhotos: 1, requireGps: true, priority: 'medium',
    isActive: true, createdBy: site.unitId === jkp.id ? houJkp.id : houJkj.id,
    createdByName: site.unitId === jkp.id ? houJkp.name : houJkj.name,
  });
  db_('schedules').insertMany([
    sched('Pemeriksaan Tandas Awam', sites[0], o1, 'weekly', [1, 4], '17:00', 'Tandas Awam'),
    sched('Pemantauan Pasar Awam', sites[1], o2, 'weekly', [2, 5], '12:00', 'Pasar Awam'),
    sched('Pemeriksaan Taman dan Landskap', sites[2], o3, 'weekly', [3], '17:00', 'Taman Awam'),
    sched('Rondaan Kawasan Pentadbiran', sites[3], o3, 'daily', [], '16:30', 'Rondaan'),
  ]);
  generateTasks_(null, getSettings_());

  const ydp = db_('users').find((u) => u.role === ROLES.YDP);
  tasksCreate_(
    {
      title: 'Periksa longkang tersumbat di Jalan Besar',
      description: 'Aduan orang awam. Periksa dan laporkan keadaan longkang dalam tempoh 3 hari.',
      assignedTo: o1.id,
      dueDate: localDateTime_(addDaysYmd_(start, 3), '17:00').toISOString(),
      requirePhoto: true,
      siteId: sites[1].id,
    },
    ydp
  );
  console.log('Data demo dicipta. Kata laluan semua akaun demo: ' + DEMO_PASSWORD);
}
