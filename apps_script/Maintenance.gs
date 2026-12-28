// e-PANTAU MDJ - Housekeeping: archive old rows, run daily jobs once.
//
// Google Sheets has no indexes: every request reads a whole tab. The tabs that grow without
// limit (location logs, notifications) are kept small by moving rows older than
// ARCHIVE_AFTER_DAYS into a separate "e-PANTAU MDJ - Arkib <year>" spreadsheet.
// Tasks, reports, issues and attendance are never archived (dashboards and records need them).

const ARCHIVE_AFTER_DAYS = 90;
const ARCHIVE_TABLES = { locationLogs: 'timestamp', notifications: 'createdAt' };

/** Runs fn at most once per Malaysian calendar day (tracked in script properties). */
function runDailyOnce_(name, fn) {
  const props = PropertiesService.getScriptProperties();
  const key = 'DAILY_' + name;
  const today = todayYmd_();
  if (props.getProperty(key) === today) return null;
  props.setProperty(key, today);
  try {
    return fn();
  } catch (e) {
    reportFailure_('Tugas harian ' + name, e);
    return null;
  }
}

function archiveOldRows_() {
  const cutoff = new Date(Date.now() - ARCHIVE_AFTER_DAYS * 86400000).toISOString();
  const moved = {};
  Object.keys(ARCHIVE_TABLES).forEach((name) => {
    moved[name] = archiveTable_(name, ARCHIVE_TABLES[name], cutoff);
  });
  console.log('Arkib: ' + JSON.stringify(moved));
  return moved;
}

// Copies old rows to the archive first, then rewrites the live tab without them.
// Must run under the script lock (the sweep holds it) so no request writes in between.
function archiveTable_(name, field, cutoff) {
  const def = SCHEMA[name];
  const sheet = ss_().getSheetByName(def.sheet);
  if (!sheet) return 0;
  const lastRow = sheet.getLastRow();
  const lastCol = sheet.getLastColumn();
  if (lastRow < 2) return 0;
  const values = sheet.getRange(1, 1, lastRow, lastCol).getValues();
  const header = values[0].map(String);
  const idCol = header.indexOf('id');
  const dateCol = header.indexOf(field);
  if (idCol === -1 || dateCol === -1) return 0;

  const keep = [];
  const old = [];
  for (let r = 1; r < values.length; r++) {
    const row = values[r];
    if (row[idCol] === '' || row[idCol] === null) continue;
    const v = row[dateCol] instanceof Date ? row[dateCol].toISOString() : String(row[dateCol] || '');
    (v && v < cutoff ? old : keep).push(row);
  }
  if (!old.length) return 0;

  // 1) Archive (skip ids already there, so a re-run after a crash does not duplicate).
  const arch = archiveSheet_(def.sheet, header);
  const archHeader = arch.header;
  const archIdCol = archHeader.indexOf('id');
  const archLast = arch.sheet.getLastRow();
  const existing = {};
  if (archLast > 1) {
    arch.sheet.getRange(2, archIdCol + 1, archLast - 1, 1).getValues().forEach((r) => (existing[r[0]] = true));
  }
  const fresh = old
    .filter((row) => !existing[row[idCol]])
    .map((row) => archHeader.map((h) => {
      const i = header.indexOf(h);
      return i === -1 ? '' : row[i];
    }));
  if (fresh.length) {
    const range = arch.sheet.getRange(archLast + 1, 1, fresh.length, archHeader.length);
    range.setNumberFormat('@');
    range.setValues(fresh);
  }

  // 2) Rewrite the live tab with the rows that stay.
  sheet.getRange(2, 1, lastRow - 1, lastCol).clearContent();
  if (keep.length) {
    const range = sheet.getRange(2, 1, keep.length, lastCol);
    range.setNumberFormat('@');
    range.setValues(keep);
  }
  delete _tables[name]; // cached row numbers are stale now
  return old.length;
}

function archiveSpreadsheet_() {
  const props = PropertiesService.getScriptProperties();
  const year = Utilities.formatDate(new Date(), TZ, 'yyyy');
  const key = 'ARCHIVE_ID_' + year;
  const id = props.getProperty(key);
  if (id) {
    try {
      return SpreadsheetApp.openById(id);
    } catch (e) {
      // deleted or no access: create a new one below
    }
  }
  const ss = SpreadsheetApp.create('e-PANTAU MDJ - Arkib ' + year);
  ss.setSpreadsheetTimeZone(TZ);
  props.setProperty(key, ss.getId());
  return ss;
}

// Returns the archive tab, with every live column present in its header.
function archiveSheet_(tabName, liveHeader) {
  const ss = archiveSpreadsheet_();
  let sheet = ss.getSheetByName(tabName);
  if (!sheet) sheet = ss.insertSheet(tabName);
  const lastCol = sheet.getLastColumn();
  const header = lastCol ? sheet.getRange(1, 1, 1, lastCol).getValues()[0].map(String).filter((h) => h) : [];
  liveHeader.forEach((h) => {
    if (h && header.indexOf(h) === -1) header.push(h);
  });
  sheet.getRange(1, 1, 1, header.length).setValues([header]).setFontWeight('bold');
  sheet.setFrozenRows(1);
  const blank = ss.getSheetByName('Sheet1') || ss.getSheetByName('Helaian1');
  if (blank && blank !== sheet && blank.getLastRow() === 0 && ss.getSheets().length > 1) ss.deleteSheet(blank);
  return { sheet: sheet, header: header };
}
