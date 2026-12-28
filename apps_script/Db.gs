// e-PANTAU MDJ - Google Sheets data layer
//
// db_('tasks').all()            -> array of records (cached for this request)
// db_('tasks').get(id)          -> record or null
// db_('tasks').where(fn)        -> filtered records
// db_('tasks').insert(obj)      -> inserted record (id generated if missing)
// db_('tasks').insertMany(arr)
// db_('tasks').update(id, patch)-> updated record
// db_('tasks').remove(id)

const TZ = 'Asia/Kuala_Lumpur';
const TZ_OFFSET = '+08:00';

let _ss = null;
const _tables = {};

function ss_() {
  if (_ss) return _ss;
  const id = PropertiesService.getScriptProperties().getProperty('SPREADSHEET_ID');
  _ss = id ? SpreadsheetApp.openById(id) : SpreadsheetApp.getActiveSpreadsheet();
  if (!_ss) throw new Error('Pangkalan data belum disediakan. Jalankan setup() dahulu.');
  return _ss;
}

function db_(name) {
  if (!_tables[name]) _tables[name] = new Table_(name);
  return _tables[name];
}

function newId_() {
  return Utilities.getUuid().replace(/-/g, '').substring(0, 20);
}

function nowIso_() {
  return new Date().toISOString();
}

class Table_ {
  constructor(name) {
    const def = SCHEMA[name];
    if (!def) throw new Error('Jadual tidak wujud: ' + name);
    this.name = name;
    this.keys = Object.keys(def.cols);
    this.types = def.cols;
    this.sheet = ss_().getSheetByName(def.sheet);
    if (!this.sheet) throw new Error('Tab "' + def.sheet + '" tiada. Jalankan setup() semula.');
    this._rows = null; // records
    this._index = null; // id -> row number (1-based sheet row)
  }

  _load() {
    if (this._rows) return;
    const lastRow = this.sheet.getLastRow();
    const lastCol = this.sheet.getLastColumn();
    this._rows = [];
    this._index = {};
    if (lastRow < 2 || lastCol < 1) return;
    const values = this.sheet.getRange(1, 1, lastRow, lastCol).getValues();
    const header = values[0].map(String);
    for (let r = 1; r < values.length; r++) {
      const row = values[r];
      if (row[0] === '' || row[0] === null) continue;
      const rec = {};
      for (let c = 0; c < header.length; c++) {
        const key = header[c];
        if (!this.types[key]) continue;
        rec[key] = decode_(row[c], this.types[key]);
      }
      this._rows.push(rec);
      this._index[rec.id] = r + 1;
    }
    this._header = header;
  }

  _headerKeys() {
    if (!this._header) {
      const lastCol = this.sheet.getLastColumn();
      this._header = this.sheet.getRange(1, 1, 1, lastCol).getValues()[0].map(String);
    }
    return this._header;
  }

  _encodeRow(rec) {
    return this._headerKeys().map((key) => encode_(rec[key], this.types[key]));
  }

  all() {
    this._load();
    return this._rows;
  }

  where(fn) {
    return this.all().filter(fn);
  }

  find(fn) {
    return this.all().find(fn) || null;
  }

  get(id) {
    if (!id) return null;
    this._load();
    const rowNum = this._index[id];
    if (!rowNum) return null;
    return this._rows.find((r) => r.id === id) || null;
  }

  insert(obj) {
    return this.insertMany([obj])[0];
  }

  insertMany(objs) {
    if (!objs.length) return [];
    this._load();
    const now = nowIso_();
    const recs = objs.map((o) => {
      const rec = Object.assign({}, o);
      if (!rec.id) rec.id = newId_();
      if (this.types.createdAt && !rec.createdAt) rec.createdAt = now;
      if (this.types.updatedAt && !rec.updatedAt) rec.updatedAt = now;
      return rec;
    });
    const startRow = Math.max(this.sheet.getLastRow(), 1) + 1;
    const header = this._headerKeys();
    const range = this.sheet.getRange(startRow, 1, recs.length, header.length);
    range.setNumberFormat('@');
    range.setValues(recs.map((r) => this._encodeRow(r)));
    recs.forEach((rec, i) => {
      const clean = this._normalise(rec);
      this._rows.push(clean);
      this._index[rec.id] = startRow + i;
    });
    return recs.map((r) => this._normalise(r));
  }

  update(id, patch) {
    this._load();
    const rowNum = this._index[id];
    if (!rowNum) throw new Error('Rekod tidak dijumpai.');
    const current = this.get(id);
    const next = Object.assign({}, current, patch, { id: id });
    if (this.types.updatedAt) next.updatedAt = nowIso_();
    const header = this._headerKeys();
    const range = this.sheet.getRange(rowNum, 1, 1, header.length);
    range.setNumberFormat('@');
    range.setValues([this._encodeRow(next)]);
    const clean = this._normalise(next);
    Object.keys(current).forEach((k) => delete current[k]);
    Object.assign(current, clean);
    return current;
  }

  // Several updates with one read and one write of the affected block of rows,
  // instead of one sheet write per record. patches = { id: patch, ... }
  updateMany(patches) {
    this._load();
    const ids = Object.keys(patches).filter((id) => this._index[id]);
    if (ids.length <= 2) return ids.map((id) => this.update(id, patches[id]));
    const header = this._headerKeys();
    const rowNums = ids.map((id) => this._index[id]);
    const first = Math.min.apply(null, rowNums);
    const last = Math.max.apply(null, rowNums);
    const range = this.sheet.getRange(first, 1, last - first + 1, header.length);
    const values = range.getValues();
    const now = nowIso_();
    const out = ids.map((id) => {
      const current = this.get(id);
      const next = Object.assign({}, current, patches[id], { id: id });
      if (this.types.updatedAt) next.updatedAt = now;
      values[this._index[id] - first] = this._encodeRow(next);
      const clean = this._normalise(next);
      Object.keys(current).forEach((k) => delete current[k]);
      Object.assign(current, clean);
      return current;
    });
    range.setNumberFormat('@');
    range.setValues(values);
    return out;
  }

  remove(id) {
    this._load();
    const rowNum = this._index[id];
    if (!rowNum) return false;
    this.sheet.deleteRow(rowNum);
    // Row numbers shift after a delete, so drop the cache.
    this._rows = null;
    this._index = null;
    return true;
  }

  // Round-trips a record through encode/decode so in-memory copies match what is stored.
  _normalise(rec) {
    const out = {};
    this.keys.forEach((k) => {
      out[k] = decode_(encode_(rec[k], this.types[k]), this.types[k]);
    });
    return out;
  }
}

// Text that starts with = + - @ could be run as a formula when someone opens the Sheet
// (e.g. a "name" like =IMPORTXML(...) sending data elsewhere). A leading apostrophe makes
// Sheets keep it as plain text; decode_ removes it again.
const FORMULA_START = /^[=+\-@]/;

function encode_(v, type) {
  if (v === undefined || v === null) return '';
  switch (type) {
    case 'b':
      return v === true || v === 'TRUE' || v === 'true' ? 'TRUE' : 'FALSE';
    case 'n':
      return v === '' || isNaN(Number(v)) ? '' : String(Number(v));
    case 'j':
      return asText_(typeof v === 'string' ? v : JSON.stringify(v));
    case 'd':
      if (v instanceof Date) return v.toISOString();
      return asText_(String(v));
    default:
      return asText_(String(v));
  }
}

function asText_(s) {
  return FORMULA_START.test(s) ? "'" + s : s;
}

function decode_(v, type) {
  if (v instanceof Date) {
    return type === 's' ? Utilities.formatDate(v, TZ, 'yyyy-MM-dd') : v.toISOString();
  }
  if (typeof v === 'string' && v.charAt(0) === "'" && FORMULA_START.test(v.substring(1))) v = v.substring(1);
  if (v === '' || v === null || v === undefined) {
    return type === 'b' ? false : null;
  }
  switch (type) {
    case 'b':
      return v === true || String(v).toUpperCase() === 'TRUE';
    case 'n': {
      const n = Number(v);
      return isNaN(n) ? null : n;
    }
    case 'j':
      try {
        return JSON.parse(v);
      } catch (e) {
        return null;
      }
    default:
      return String(v);
  }
}

// ---------- date helpers (Malaysia time, UTC+8, no DST) ----------

function ymd_(date) {
  return Utilities.formatDate(date, TZ, 'yyyy-MM-dd');
}

function todayYmd_() {
  return ymd_(new Date());
}

// "2026-10-15" + "17:00" -> Date at 17:00 Malaysia time
function localDateTime_(ymd, hhmm) {
  return new Date(ymd + 'T' + (hhmm || '00:00') + ':00' + TZ_OFFSET);
}

function addDaysYmd_(ymd, days) {
  const d = localDateTime_(ymd, '12:00');
  d.setUTCDate(d.getUTCDate() + days);
  return ymd_(d);
}

// ISO weekday 1 = Monday ... 7 = Sunday
function isoWeekday_(ymd) {
  const day = localDateTime_(ymd, '12:00').getUTCDay();
  return day === 0 ? 7 : day;
}

function formatMy_(iso) {
  if (!iso) return '-';
  return Utilities.formatDate(new Date(iso), TZ, "d/M/yyyy, h.mm a");
}
