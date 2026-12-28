// Minimal in-memory mock of the Google Apps Script services used by apps_script/*.gs,
// so the backend can be exercised with Node before deploying.

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const vm = require('vm');

class Range {
  constructor(sheet, row, col, nr, nc) {
    Object.assign(this, { sheet, row, col, nr, nc });
  }
  getValues() {
    const out = [];
    for (let r = 0; r < this.nr; r++) {
      const src = this.sheet.data[this.row - 1 + r] || [];
      const line = [];
      for (let c = 0; c < this.nc; c++) {
        const v = src[this.col - 1 + c];
        line.push(v === undefined ? '' : v);
      }
      out.push(line);
    }
    return out;
  }
  setValues(values) {
    if (values.length !== this.nr || values.some((v) => v.length !== this.nc)) {
      throw new Error('setValues dimension mismatch');
    }
    values.forEach((line, r) => {
      const idx = this.row - 1 + r;
      while (this.sheet.data.length <= idx) this.sheet.data.push([]);
      line.forEach((v, c) => {
        // Text-formatted cells: Sheets keeps exactly what was written, as a string.
        this.sheet.data[idx][this.col - 1 + c] = v === null || v === undefined ? '' : String(v);
      });
    });
    return this;
  }
  clearContent() {
    for (let r = 0; r < this.nr; r++) {
      const line = this.sheet.data[this.row - 1 + r];
      if (!line) continue;
      for (let c = 0; c < this.nc; c++) line[this.col - 1 + c] = '';
    }
    return this;
  }
  setNumberFormat() { return this; }
  setFontWeight() { return this; }
  setBackground() { return this; }
}

class Sheet {
  constructor(name) {
    this.name = name;
    this.data = [];
  }
  getName() { return this.name; }
  getLastRow() {
    for (let i = this.data.length - 1; i >= 0; i--) {
      if ((this.data[i] || []).some((v) => v !== '' && v !== undefined)) return i + 1;
    }
    return 0;
  }
  getLastColumn() {
    return this.data.reduce((m, row) => {
      let last = 0;
      (row || []).forEach((v, i) => { if (v !== '' && v !== undefined) last = i + 1; });
      return Math.max(m, last);
    }, 0);
  }
  getMaxRows() { return Math.max(1000, this.data.length); }
  getRange(row, col, nr, nc) { return new Range(this, row, col, nr || 1, nc || 1); }
  deleteRow(r) { this.data.splice(r - 1, 1); }
  setFrozenRows() {}
}

class Spreadsheet {
  constructor(id, name) {
    this.sheets = [new Sheet('Sheet1')];
    this.id = id || 'SPREADSHEET_TEST';
    this.name = name || 'e-PANTAU MDJ - Pangkalan Data';
  }
  getName() { return this.name; }
  getSheetByName(n) { return this.sheets.find((s) => s.name === n) || null; }
  insertSheet(n) { const s = new Sheet(n); this.sheets.push(s); return s; }
  getSheets() { return this.sheets; }
  deleteSheet(s) { this.sheets = this.sheets.filter((x) => x !== s); }
  getId() { return this.id; }
  getUrl() { return 'https://docs.google.com/spreadsheets/d/' + this.id; }
  setSpreadsheetTimeZone() {}
}

function pad(n, w = 2) { return String(n).padStart(w, '0'); }

// Supports the patterns used by the backend.
function formatDate(date, tz, pattern) {
  const parts = {};
  new Intl.DateTimeFormat('en-GB', {
    timeZone: tz, year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', second: '2-digit', hour12: false,
  }).formatToParts(date).forEach((p) => (parts[p.type] = p.value));
  const H = Number(parts.hour) % 24;
  const h12 = H % 12 === 0 ? 12 : H % 12;
  return pattern
    .replace(/yyyy/g, parts.year)
    .replace(/MM/g, parts.month)
    .replace(/dd/g, parts.day)
    .replace(/HH/g, pad(H))
    .replace(/mm/g, parts.minute)
    .replace(/ss/g, parts.second)
    .replace(/\bd\b/g, String(Number(parts.day)))
    .replace(/\bM\b/g, String(Number(parts.month)))
    .replace(/\bh\b/g, String(h12))
    .replace(/'?\ba\b'?/g, H < 12 ? 'AM' : 'PM');
}

function createRuntime(options = {}) {
  const ss = new Spreadsheet();
  const props = {};
  const cache = {};
  const mails = [];
  const files = [];
  const folders = {};
  const triggers = [];
  const spreadsheets = {}; // spreadsheets created by the code (archives), by id
  const mail = { quota: 100 }; // daily quota; tests may lower it
  const session = {}; // activeEmail: undefined = owner in the editor, "" = anonymous web visitor

  const makeFolder = (name) => {
    const id = 'F' + Object.keys(folders).length;
    const children = [];
    const folder = {
      getId: () => id,
      getName: () => name,
      setTrashed: (v) => { folder.trashed = v; return folder; },
      createFolder: (n) => { const f = makeFolder(n); children.push(f); return f; },
      getFoldersByName: (n) => {
        const list = children.filter((c) => c.getName() === n);
        return { hasNext: () => list.length > 0, next: () => list.shift() };
      },
      createFile: (blob) => {
        const fid = 'FILE' + files.length;
        const file = { blob, id: fid, getId: () => fid, setSharing: () => file };
        files.push(file);
        return file;
      },
    };
    folders[id] = folder;
    return folder;
  };

  // Controllable clock: tests pin "now" and move it forward to cross deadlines.
  let offsetMs = 0;
  const RealDate = Date;
  class FakeDate extends RealDate {
    constructor(...args) {
      if (args.length === 0) super(RealDate.now() + offsetMs);
      else super(...args);
    }
    static now() {
      return RealDate.now() + offsetMs;
    }
  }
  const clock = {
    set: (iso) => { offsetMs = new RealDate(iso).getTime() - RealDate.now(); },
    advance: (ms) => { offsetMs += ms; },
    now: () => RealDate.now() + offsetMs,
  };

  const globals = {
    Date: FakeDate,
    console: options.quiet ? { log() {}, warn() {}, error() {} } : console,
    SpreadsheetApp: {
      getActiveSpreadsheet: () => ss,
      // The main database keeps its fixed id; other spreadsheets (archives) get their own.
      openById: (id) => {
        if (id === ss.getId()) return ss;
        if (!spreadsheets[id]) throw new Error('Spreadsheet not found: ' + id);
        return spreadsheets[id];
      },
      create: (name) => {
        const created = new Spreadsheet('SS' + (Object.keys(spreadsheets).length + 1), name);
        spreadsheets[created.getId()] = created;
        return created;
      },
    },
    PropertiesService: {
      getScriptProperties: () => ({
        getProperty: (k) => (k in props ? props[k] : null),
        setProperty: (k, v) => { props[k] = String(v); },
        deleteProperty: (k) => { delete props[k]; },
        getProperties: () => Object.assign({}, props),
      }),
    },
    CacheService: {
      getScriptCache: () => ({
        get: (k) => (k in cache ? cache[k] : null),
        put: (k, v) => { cache[k] = v; },
        remove: (k) => { delete cache[k]; },
      }),
    },
    LockService: {
      getScriptLock: () => ({ waitLock() {}, tryLock: () => true, releaseLock() {} }),
    },
    Session: {
      getEffectiveUser: () => ({ getEmail: () => options.ownerEmail || 'pentadbir@gmail.com' }),
      // Owner running from the editor by default; tests set session.activeEmail = '' to act as an anonymous browser.
      getActiveUser: () => ({ getEmail: () => (session.activeEmail !== undefined ? session.activeEmail : options.ownerEmail || 'pentadbir@gmail.com') }),
    },
    HtmlService: {
      XFrameOptionsMode: { DEFAULT: 'DEFAULT', ALLOWALL: 'ALLOWALL' },
      createTemplateFromFile: (name) => ({
        evaluate: () => {
          const page = { kind: 'html', file: name, setTitle(t) { page.title = t; return page; }, addMetaTag() { return page; }, setXFrameOptionsMode() { return page; } };
          return page;
        },
      }),
      createHtmlOutputFromFile: (name) => ({ getContent: () => fs.readFileSync(path.join(__dirname, '..', 'apps_script', name + '.html'), 'utf8') }),
    },
    Utilities: {
      getUuid: () => crypto.randomUUID(),
      DigestAlgorithm: { SHA_256: 'sha256' },
      Charset: { UTF_8: 'utf8' },
      computeDigest: (alg, str) => Array.from(crypto.createHash(alg).update(str, 'utf8').digest()).map((b) => (b > 127 ? b - 256 : b)),
      formatDate,
      base64Decode: (s) => Array.from(Buffer.from(s, 'base64')),
      newBlob: (bytes, mime, name) => ({ bytes, mime, name }),
    },
    DriveApp: {
      Access: { ANYONE_WITH_LINK: 'ANYONE_WITH_LINK' },
      Permission: { VIEW: 'VIEW' },
      createFolder: (n) => makeFolder(n),
      getFolderById: (id) => { if (!folders[id]) throw new Error('no folder'); return folders[id]; },
      // Only archive spreadsheets are opened as files (to trash them).
      getFileById: (id) => {
        if (!spreadsheets[id]) throw new Error('no file');
        return { setTrashed: (v) => { spreadsheets[id].trashed = v; } };
      },
    },
    MailApp: {
      getRemainingDailyQuota: () => mail.quota - mails.length,
      sendEmail: (m) => mails.push(m),
    },
    ContentService: {
      MimeType: { JSON: 'json' },
      createTextOutput: (s) => ({ content: s, setMimeType() { return this; } }),
    },
    ScriptApp: {
      getProjectTriggers: () => triggers,
      deleteTrigger: (t) => triggers.splice(triggers.indexOf(t), 1),
      newTrigger: (fn) => {
        const t = { fn, getHandlerFunction: () => fn };
        const chain = { timeBased: () => chain, everyMinutes: (m) => { t.minutes = m; return chain; }, create: () => { triggers.push(t); return t; } };
        return chain;
      },
    },
  };

  const context = vm.createContext(globals);
  const dir = path.join(__dirname, '..', 'apps_script');
  // Same order clasp pushes them (alphabetical) - the code must not depend on order.
  fs.readdirSync(dir)
    .filter((f) => f.endsWith('.gs'))
    .sort()
    .forEach((f) => vm.runInContext(fs.readFileSync(path.join(dir, f), 'utf8'), context, { filename: f }));
  // setup() gives the first admin a random password; tests pin it so they can log in.
  if (!options.randomAdminPassword) vm.runInContext("newAdminPassword_ = () => 'Admin@1234';", context);

  // Each web request in Apps Script starts with fresh globals; emulate by clearing the table cache.
  const resetRequest = () => vm.runInContext('Object.keys(_tables).forEach((k) => delete _tables[k]); _routes = null;', context);

  const call = (action, params, token) => {
    resetRequest();
    const out = context.doPost({ postData: { contents: JSON.stringify({ action, params, token }) } });
    return JSON.parse(out.content);
  };

  return { context, ss, props, mails, files, triggers, call, resetRequest, clock, session, spreadsheets, mail, run: (code) => { resetRequest(); return vm.runInContext(code, context); } };
}

module.exports = { createRuntime };
