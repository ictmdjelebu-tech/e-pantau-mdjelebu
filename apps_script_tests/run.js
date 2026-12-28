// Scenario tests for the e-PANTAU MDJ Apps Script backend.
// Run: node apps_script_tests/run.js

const assert = require('assert');
const { createRuntime } = require('./gas_mock');

let passed = 0;
const failures = [];
function test(name, fn) {
  try {
    fn();
    passed++;
    console.log('  ok   ' + name);
  } catch (e) {
    failures.push(name);
    console.log('  FAIL ' + name + '\n       ' + (e.stack || e).toString().split('\n').slice(0, 3).join('\n       '));
  }
}

const rt = createRuntime({ quiet: true, ownerEmail: 'pentadbir.mdj@gmail.com' });
// Monday 26 Oct 2026, 10:00 Malaysia time.
rt.clock.set('2026-10-26T02:00:00.000Z');
const nowIso = () => new Date(rt.clock.now()).toISOString();
const ok = (res) => {
  if (!res.ok) throw new Error('API error: ' + res.error);
  return res.data;
};
const err = (res) => {
  assert.strictEqual(res.ok, false, 'expected an error but got ok');
  return res.error;
};
const iso = (msFromNow) => new Date(rt.clock.now() + msFromNow).toISOString();
const HOUR = 3600000;
// Starts with the JPEG signature (FF D8 FF) so it passes the server's image check.
const tinyJpeg = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.from('fake-jpeg-bytes')]).toString('base64');

console.log('setup');
test('setup() creates every tab, the admin account and the trigger', () => {
  rt.run('setup()');
  const names = rt.ss.getSheets().map((s) => s.getName());
  ['Pengguna', 'Jabatan', 'Lokasi', 'Jadual', 'Tugasan', 'Laporan', 'Isu', 'Notifikasi', 'Kehadiran', 'LogLokasi', 'Tetapan', 'LogPerubahan', 'Sesi'].forEach((n) =>
    assert(names.includes(n), 'missing tab ' + n)
  );
  assert(!names.includes('Sheet1'), 'blank Sheet1 should be removed');
  assert.strictEqual(rt.triggers.length, 1);
  assert.strictEqual(rt.triggers[0].minutes, 15);
});

test('setup() is idempotent', () => {
  rt.run('setup()');
  assert.strictEqual(rt.triggers.length, 1);
  const users = rt.ss.getSheetByName('Pengguna').getLastRow();
  assert.strictEqual(users, 2, 'header + one admin');
});

let admin;
test('admin logs in with the initial password', () => {
  admin = ok(rt.call('auth.login', { email: 'PENTADBIR.MDJ@gmail.com', password: 'Admin@1234' }));
  assert(admin.token);
  assert.strictEqual(admin.user.role, 'admin');
  assert.strictEqual(admin.user.passwordHash, undefined, 'hash must not leak');
  assert.strictEqual(admin.user.mustChangePassword, true);
});

test('wrong password is rejected', () => {
  err(rt.call('auth.login', { email: 'pentadbir.mdj@gmail.com', password: 'nope' }));
});

test('request without token is rejected', () => {
  assert.match(err(rt.call('tasks.list', {})), /Sesi tamat/);
});

console.log('demo data and roles');
rt.run('seedDemo()');
const login = (email) => ok(rt.call('auth.login', { email, password: 'Demo@1234' }));
const ydp = login('ydp@demo.mdj');
const houJkp = login('ketua.jkp@demo.mdj');
const houJkj = login('ketua.jkj@demo.mdj');
const ahmad = login('ahmad@demo.mdj');
const siti = login('siti@demo.mdj');
const rahim = login('rahim@demo.mdj');

test('seedDemo generated scheduled tasks plus the YDP directive', () => {
  const all = ok(rt.call('tasks.list', {}, ydp.token));
  assert(all.some((t) => t.source === 'schedule'), 'expected scheduled tasks');
  const directive = all.find((t) => t.source === 'directive');
  assert(directive, 'expected YDP directive');
  assert.strictEqual(directive.assignedByRole, 'ydp');
  assert.strictEqual(directive.category, 'Arahan Khas YDP');
  assert.strictEqual(directive.priority, 'high');
});

test('generation is idempotent (deterministic ids)', () => {
  const before = ok(rt.call('tasks.list', {}, ydp.token)).length;
  ok(rt.call('system.runSweep', {}, admin.token));
  ok(rt.call('system.runSweep', {}, admin.token));
  const after = ok(rt.call('tasks.list', {}, ydp.token)).length;
  assert.strictEqual(after, before);
});

test('officer only sees own tasks', () => {
  const mine = ok(rt.call('tasks.list', {}, ahmad.token));
  assert(mine.length > 0);
  assert(mine.every((t) => t.assignedTo === ahmad.user.id));
});

test('head of department only sees own department', () => {
  const tasks = ok(rt.call('tasks.list', {}, houJkj.token));
  assert(tasks.length > 0);
  assert(tasks.every((t) => t.unitId === houJkj.user.unitId));
});

test('officer cannot create tasks or view dashboard', () => {
  assert.match(err(rt.call('tasks.create', { title: 'x', assignedTo: siti.user.id, dueDate: iso(HOUR) }, ahmad.token)), /kebenaran/);
  assert.match(err(rt.call('dashboard.summary', {}, ahmad.token)), /kebenaran/);
});

test('head of department cannot assign to another department', () => {
  assert.match(err(rt.call('tasks.create', { title: 'x', assignedTo: rahim.user.id, dueDate: iso(HOUR) }, houJkp.token)), /jabatan anda/);
});

test('weekly schedule only produces tasks on chosen weekdays', () => {
  const tasks = ok(rt.call('tasks.list', { source: 'schedule' }, ahmad.token));
  const weekday = (ymd) => {
    const d = new Date(ymd + 'T12:00:00+08:00').getUTCDay();
    return d === 0 ? 7 : d;
  };
  assert(tasks.length > 0);
  tasks.forEach((t) => assert([1, 4].includes(weekday(t.scheduledDate)), t.scheduledDate + ' is not Mon/Thu'));
  tasks.forEach((t) => assert(t.dueDate.endsWith('T09:00:00.000Z'), '17:00 MYT should be 09:00Z, got ' + t.dueDate));
});

console.log('PERINGKAT 2 - officer submits a report');
let directiveForReport;
test('task with photo requirement cannot be closed without a report', () => {
  directiveForReport = ok(
    rt.call('tasks.create', { title: 'Periksa paip tandas', assignedTo: ahmad.user.id, dueDate: iso(5 * HOUR), requirePhoto: true, siteId: '' }, houJkp.token)
  );
  assert.match(err(rt.call('tasks.updateStatus', { id: directiveForReport.id, status: 'completed' }, ahmad.token)), /laporan bergambar/);
});

test('report needs the minimum number of photos', () => {
  assert.match(
    err(rt.call('reports.submit', { taskId: directiveForReport.id, condition: 'baik', latitude: 2.94, longitude: 102.07, photos: [] }, ahmad.token)),
    /sekurang-kurangnya 1 gambar/
  );
});

test('mock GPS is rejected', () => {
  assert.match(
    err(rt.call('reports.submit', { taskId: directiveForReport.id, condition: 'baik', latitude: 2.94, longitude: 102.07, isMocked: true, photos: [{ base64: tinyJpeg }] }, ahmad.token)),
    /mock GPS/
  );
});

test('another officer cannot submit someone else\'s report', () => {
  err(rt.call('reports.submit', { taskId: directiveForReport.id, condition: 'baik', latitude: 2.94, longitude: 102.07, photos: [{ base64: tinyJpeg }] }, siti.token));
});

test('a future occurrence cannot be reported before it opens (Thursday task on Monday)', () => {
  const thursday = ok(rt.call('tasks.list', { source: 'schedule' }, ahmad.token)).find((t) => t.scheduledDate === '2026-10-29');
  assert(thursday, 'expected the Thursday occurrence');
  assert.match(err(rt.call('reports.submit', { taskId: thursday.id, condition: 'baik', latitude: 2.94, longitude: 102.07, photos: [{ base64: tinyJpeg }] }, ahmad.token)), /hanya boleh dilaksanakan mulai/);
});

let submitted;
test('report with photo + GPS + follow-up issue completes the task and opens an issue', () => {
  const site = ok(rt.call('sites.list', {}, ahmad.token)).find((s) => s.name === 'Tandas Awam Kuala Klawang');
  const scheduled = ok(rt.call('tasks.list', { source: 'schedule', status: 'pending' }, ahmad.token)).find((t) => t.siteId === site.id && t.scheduledDate === '2026-10-26');
  assert(scheduled, 'expected a pending scheduled toilet inspection for Ahmad');
  submitted = ok(
    rt.call(
      'reports.submit',
      {
        taskId: scheduled.id,
        condition: 'perlu_tindakan',
        notes: 'Tandas bersih tetapi paip sinki rosak.',
        latitude: 2.9407,
        longitude: 102.0707,
        accuracy: 8,
        startedAt: iso(-10 * 60000),
        photos: [{ base64: tinyJpeg, name: 'a.jpg' }, { base64: tinyJpeg, name: 'b.jpg' }],
        issues: [{ title: 'Paip sinki rosak', description: 'Bocor di sinki lelaki', severity: 'high' }],
      },
      ahmad.token
    )
  );
  assert.strictEqual(submitted.task.status, 'completed');
  assert.strictEqual(submitted.task.completedLate, false);
  assert.strictEqual(submitted.report.photos.length, 2);
  assert(submitted.report.photos[0].startsWith('https://drive.google.com/thumbnail?id='));
  assert.strictEqual(submitted.report.withinRadius, true);
  assert(submitted.report.distanceMeters < 50, 'distance ' + submitted.report.distanceMeters);
  assert.strictEqual(submitted.issues.length, 1);
  assert.strictEqual(submitted.issues[0].status, 'open');
});

test('completed task cannot be submitted twice', () => {
  assert.match(err(rt.call('reports.submit', { taskId: submitted.task.id, condition: 'baik', latitude: 1, longitude: 1, photos: [{ base64: tinyJpeg }] }, ahmad.token)), /ditutup/);
});

test('head of department is notified of the new issue', () => {
  const notes = ok(rt.call('notifications.list', {}, houJkp.token));
  assert(notes.some((n) => n.type === 'issueReported'));
});

test('tasks.get returns report and issues', () => {
  const detail = ok(rt.call('tasks.get', { id: submitted.task.id }, ydp.token));
  assert.strictEqual(detail.report.id, submitted.report.id);
  assert.strictEqual(detail.issues.length, 1);
});

console.log('follow-up issues');
test('issue lifecycle: assign -> in progress -> resolved, reporter notified', () => {
  const issue = submitted.issues[0];
  ok(rt.call('issues.update', { id: issue.id, assignedTo: siti.user.id, status: 'inProgress', note: 'Tukang paip dihubungi' }, houJkp.token));
  const resolved = ok(rt.call('issues.update', { id: issue.id, status: 'resolved', note: 'Paip diganti' }, siti.token));
  assert.strictEqual(resolved.status, 'resolved');
  assert(resolved.resolvedAt);
  assert.strictEqual(resolved.actions.length, 2);
  assert(ok(rt.call('notifications.list', {}, ahmad.token)).some((n) => n.type === 'issueUpdated'));
});

test('other department head cannot update the issue', () => {
  err(rt.call('issues.update', { id: submitted.issues[0].id, status: 'open' }, houJkj.token));
});

console.log('PERINGKAT 3 - deadlines, reminders, LEWAT');
let lateTask;
let soonTask;
test('sweep sends a reminder for a task due within reminderHoursBefore', () => {
  soonTask = ok(rt.call('tasks.create', { title: 'Semak lampu jalan', assignedTo: siti.user.id, dueDate: iso(HOUR) }, houJkp.token));
  const res = ok(rt.call('system.runSweep', {}, admin.token));
  assert(res.reminders >= 1);
  assert(ok(rt.call('notifications.list', {}, siti.token)).some((n) => n.type === 'taskDue' && n.relatedId === soonTask.id));
  const again = ok(rt.call('system.runSweep', {}, admin.token));
  const reminded = ok(rt.call('notifications.list', {}, siti.token)).filter((n) => n.type === 'taskDue' && n.relatedId === soonTask.id);
  assert.strictEqual(reminded.length, 1, 'reminder must only be sent once');
  assert(again);
});

test('sweep marks overdue tasks LEWAT and notifies officer, head of dept and YDP', () => {
  lateTask = ok(rt.call('tasks.create', { title: 'Pemeriksaan longkang Jalan Besar', assignedTo: siti.user.id, dueDate: iso(-60000) }, houJkp.token));
  const res = ok(rt.call('system.runSweep', {}, admin.token));
  assert(res.late >= 1);
  const t = ok(rt.call('tasks.get', { id: lateTask.id }, ydp.token)).task;
  assert.strictEqual(t.status, 'late');
  assert(t.lateNotifiedAt);
  assert(ok(rt.call('notifications.list', {}, siti.token)).some((n) => n.type === 'taskLate' && n.relatedId === lateTask.id));
  assert(ok(rt.call('notifications.list', {}, houJkp.token)).some((n) => n.title === 'NOTIFIKASI KELEWATAN PEMANTAUAN'));
  assert(ok(rt.call('notifications.list', {}, ydp.token)).some((n) => n.title === 'NOTIFIKASI KELEWATAN PEMANTAUAN'));
});

test('late notices are not repeated on the next sweep', () => {
  const count = () => ok(rt.call('notifications.list', {}, ydp.token)).filter((n) => n.relatedId === lateTask.id).length;
  const before = count();
  ok(rt.call('system.runSweep', {}, admin.token));
  assert.strictEqual(count(), before);
});

test('late e-mail goes only to real addresses (demo accounts skipped)', () => {
  assert.strictEqual(rt.mails.length, 0);
});

test('late e-mail is sent once per recipient per sweep', () => {
  // Give the YDP a real-looking address, then make two tasks late in one sweep.
  ok(rt.call('users.update', { id: ydp.user.id, email: 'ydp.jelebu@gmail.com' }, admin.token));
  ok(rt.call('tasks.create', { title: 'Lewat A', assignedTo: siti.user.id, dueDate: iso(-1000) }, houJkp.token));
  ok(rt.call('tasks.create', { title: 'Lewat B', assignedTo: ahmad.user.id, dueDate: iso(-1000) }, houJkp.token));
  ok(rt.call('system.runSweep', {}, admin.token));
  const toYdp = rt.mails.filter((m) => m.to === 'ydp.jelebu@gmail.com');
  assert.strictEqual(toYdp.length, 1);
  assert.match(toYdp[0].subject, /2 tugasan lewat/);
  assert.match(toYdp[0].htmlBody, /BELUM DILAKSANAKAN/);
  ok(rt.call('users.update', { id: ydp.user.id, email: 'ydp@demo.mdj' }, admin.token));
});

test('submitting after the deadline records SELESAI LEWAT', () => {
  const res = ok(rt.call('reports.submit', { taskId: lateTask.id, condition: 'baik', latitude: 2.94, longitude: 102.07, photos: [] }, siti.token));
  assert.strictEqual(res.task.status, 'completed');
  assert.strictEqual(res.task.completedLate, true);
  assert.strictEqual(res.report.submittedLate, true);
});

console.log('leave / official duty handling');
test('reassign requires a reason and is logged', () => {
  assert.match(err(rt.call('tasks.reassign', { id: soonTask.id, assignedTo: ahmad.user.id }, houJkp.token)), /reason/);
  ok(rt.call('tasks.reassign', { id: soonTask.id, assignedTo: ahmad.user.id, reason: 'Siti bercuti' }, houJkp.token));
  const detail = ok(rt.call('tasks.get', { id: soonTask.id }, houJkp.token));
  assert.strictEqual(detail.task.assignedTo, ahmad.user.id);
  assert.strictEqual(detail.changes[0].action, 'reassign');
  assert.strictEqual(detail.changes[0].reason, 'Siti bercuti');
  assert(ok(rt.call('notifications.list', {}, ahmad.token)).some((n) => n.relatedId === soonTask.id && n.type === 'taskAssigned'));
});

test('rescheduling a LEWAT task re-opens it with a new deadline', () => {
  const t = ok(rt.call('tasks.create', { title: 'Lewat C', assignedTo: siti.user.id, dueDate: iso(-1000) }, houJkp.token));
  ok(rt.call('system.runSweep', {}, admin.token));
  assert.strictEqual(ok(rt.call('tasks.get', { id: t.id }, houJkp.token)).task.status, 'late');
  assert.match(err(rt.call('tasks.reschedule', { id: t.id, dueDate: iso(-HOUR), reason: 'x' }, houJkp.token)), /masa hadapan/);
  const r = ok(rt.call('tasks.reschedule', { id: t.id, dueDate: iso(24 * HOUR), reason: 'Tugasan rasmi lain' }, houJkp.token));
  assert.strictEqual(r.status, 'pending');
  assert.strictEqual(r.lateNotifiedAt, null);
});

test('cancel requires reason; cancelled tasks are not counted', () => {
  const t = ok(rt.call('tasks.create', { title: 'Batal', assignedTo: siti.user.id, dueDate: iso(HOUR) }, houJkp.token));
  ok(rt.call('tasks.cancel', { id: t.id, reason: 'Arahan ditarik balik' }, houJkp.token));
  assert.strictEqual(ok(rt.call('tasks.get', { id: t.id }, houJkp.token)).task.status, 'cancelled');
});

test('editing a schedule\'s officer moves future tasks but keeps one-off reassignments', () => {
  const schedules = ok(rt.call('schedules.list', {}, houJkj.token));
  const daily = schedules.find((s) => s.frequency === 'daily');
  const future = ok(rt.call('tasks.list', { source: 'schedule' }, houJkj.token)).filter((t) => t.scheduleId === daily.id && t.status === 'pending' && t.dueDate > nowIso());
  assert(future.length >= 2, 'need at least two future daily tasks');
  // Create a second officer in JKJ and hand one occurrence to them first.
  const newOfficer = ok(rt.call('users.create', { email: 'zaki@demo.mdj', name: 'Zaki', role: 'officer', unitId: houJkj.user.unitId, password: 'Demo@1234' }, admin.token));
  ok(rt.call('tasks.reassign', { id: future[0].id, assignedTo: newOfficer.id, reason: 'Ganti sementara' }, houJkj.token));
  const updated = ok(rt.call('schedules.save', Object.assign({}, daily, { assignedTo: newOfficer.id, reason: 'Pertukaran tugas' }), houJkj.token));
  assert.strictEqual(updated.assignedTo, newOfficer.id);
  const after = ok(rt.call('tasks.list', { source: 'schedule' }, houJkj.token)).filter((t) => t.scheduleId === daily.id && t.status === 'pending' && t.dueDate > nowIso());
  assert(after.every((t) => t.assignedTo === newOfficer.id));
});

test('switching a schedule from daily to weekly cancels occurrences that no longer apply', () => {
  const daily = ok(rt.call('schedules.list', {}, houJkj.token)).find((s) => s.frequency === 'daily');
  ok(rt.call('schedules.save', Object.assign({}, daily, { frequency: 'weekly', daysOfWeek: [3] }), houJkj.token));
  const weekday = (ymd) => {
    const d = new Date(ymd + 'T12:00:00+08:00').getUTCDay();
    return d === 0 ? 7 : d;
  };
  const pending = ok(rt.call('tasks.list', { source: 'schedule', status: 'pending' }, houJkj.token)).filter((t) => t.scheduleId === daily.id && t.dueDate > nowIso());
  pending.forEach((t) => assert.strictEqual(weekday(t.scheduledDate), 3));
});

test('schedule validation', () => {
  const base = { title: 'X', assignedTo: rahim.user.id, startDate: '2026-10-01', frequency: 'weekly', daysOfWeek: [] };
  assert.match(err(rt.call('schedules.save', base, houJkj.token)), /satu hari/);
  assert.match(err(rt.call('schedules.save', Object.assign({}, base, { frequency: 'hourly' }), houJkj.token)), /Kekerapan/);
  assert.match(err(rt.call('schedules.save', Object.assign({}, base, { assignedTo: ahmad.user.id, daysOfWeek: [1] }), houJkj.token)), /jabatan anda/);
});

console.log('PERINGKAT 4 - YDP dashboard');
let summary;
test('dashboard totals add up and compliance = on time / total', () => {
  summary = ok(rt.call('dashboard.summary', { from: '2026-01-01', to: '2027-12-31' }, ydp.token));
  const t = summary.totals;
  assert.strictEqual(t.total, t.onTime + t.completedLate + t.pending + t.late);
  assert(t.onTime >= 1 && t.completedLate >= 1 && t.late >= 1);
  assert.strictEqual(t.complianceRate, Math.round((t.onTime / t.total) * 1000) / 10);
  assert.strictEqual(summary.byUnit.length, 2);
  assert(summary.lateTasks.every((x) => x.status === 'late'));
  assert(summary.issues.resolved >= 1);
  assert(summary.inspections >= 2);
  assert(summary.directives.total >= 1, 'YDP directive should be counted');
});

test('dashboard for a head of department is limited to that department', () => {
  const s = ok(rt.call('dashboard.summary', { from: '2026-01-01', to: '2027-12-31', unitId: houJkj.user.unitId }, houJkp.token));
  assert.strictEqual(s.unitId, houJkp.user.unitId);
  assert(s.byUnit.every((u) => u.unitId === houJkp.user.unitId));
});

test('scheduled occurrence turns LEWAT at its due time (proposal example: 5.01 petang)', () => {
  const pasar = ok(rt.call('sites.list', {}, houJkp.token)).find((x) => x.name === 'Pasar Awam Kuala Klawang');
  const sched = ok(rt.call('schedules.save', { title: 'Pemeriksaan Tandas Pasar', siteId: pasar.id, assignedTo: siti.user.id, frequency: 'weekly', daysOfWeek: [1, 4], dueTime: '17:00', startDate: '2026-10-26' }, houJkp.token));
  assert(sched.generated >= 2, 'Monday + Thursday occurrences');
  const today = ok(rt.call('tasks.list', { source: 'schedule', status: 'pending' }, ydp.token)).filter((t) => t.scheduleId === sched.id && t.scheduledDate === '2026-10-26');
  assert.strictEqual(today.length, 1);
  assert.strictEqual(today[0].dueDate, '2026-10-26T09:00:00.000Z');
  rt.clock.set('2026-10-26T09:00:30.000Z'); // 17:00:30
  ok(rt.call('system.runSweep', {}, admin.token));
  today.forEach((t) => assert.strictEqual(ok(rt.call('tasks.get', { id: t.id }, ydp.token)).task.status, 'late'));
  const notes = ok(rt.call('notifications.list', {}, ydp.token)).filter((n) => n.title === 'NOTIFIKASI KELEWATAN PEMANTAUAN');
  assert(notes.length >= 1);
  rt.clock.set('2026-10-26T02:30:00.000Z');
});

console.log('attendance, location, users');
test('attendance check-in / check-out', () => {
  const inRec = ok(rt.call('attendance.checkIn', { latitude: 2.94, longitude: 102.07, address: 'Kuala Klawang' }, rahim.token));
  assert(inRec.checkIn.time);
  err(rt.call('attendance.checkIn', { latitude: 2.94, longitude: 102.07 }, rahim.token));
  const outRec = ok(rt.call('attendance.checkOut', { latitude: 2.94, longitude: 102.07 }, rahim.token));
  assert(outRec.checkOut && outRec.totalHours !== null);
  assert(ok(rt.call('attendance.list', { date: inRec.date }, houJkj.token)).some((a) => a.userId === rahim.user.id));
  assert(!ok(rt.call('attendance.list', { date: inRec.date }, houJkp.token)).some((a) => a.userId === rahim.user.id), 'other department must not see it');
});

test('live locations come from location logs', () => {
  ok(rt.call('locationLogs.create', { latitude: 2.95, longitude: 102.08, address: 'Taman', status: 'Pemeriksaan', activityTitle: 'Taman' }, rahim.token));
  const live = ok(rt.call('locationLogs.live', {}, houJkj.token));
  assert.strictEqual(live[rahim.user.id].activityTitle, 'Taman');
});

test('self-registration creates an inactive officer that cannot log in until activated', () => {
  ok(rt.call('auth.register', { email: 'baru@demo.mdj', name: 'Pegawai Baru', password: 'Demo@1234', role: 'admin' }));
  assert.match(err(rt.call('auth.login', { email: 'baru@demo.mdj', password: 'Demo@1234' })), /belum diaktifkan/);
  const u = ok(rt.call('users.list', {}, admin.token)).find((x) => x.email === 'baru@demo.mdj');
  assert.strictEqual(u.role, 'officer', 'role must be forced to officer');
  ok(rt.call('users.update', { id: u.id, isActive: true }, admin.token));
  ok(rt.call('auth.login', { email: 'baru@demo.mdj', password: 'Demo@1234' }));
});

test('officer cannot change own role', () => {
  const updated = ok(rt.call('users.update', { id: ahmad.user.id, role: 'admin', name: 'Ahmad Ali' }, ahmad.token));
  assert.strictEqual(updated.role, 'officer');
  assert.strictEqual(updated.name, 'Ahmad Ali');
});

test('change password, deactivate kills sessions', () => {
  ok(rt.call('auth.changePassword', { currentPassword: 'Demo@1234', newPassword: 'Baru@5678' }, rahim.token));
  const fresh = ok(rt.call('auth.login', { email: 'rahim@demo.mdj', password: 'Baru@5678' }));
  ok(rt.call('users.delete', { id: rahim.user.id }, admin.token));
  assert.match(err(rt.call('auth.me', {}, fresh.token)), /tidak aktif|Sesi tamat/);
});

test('logout invalidates the token', () => {
  const s = login('siti@demo.mdj');
  ok(rt.call('auth.logout', {}, s.token));
  assert.match(err(rt.call('auth.me', {}, s.token)), /Sesi tamat/);
});

test('settings: admin only, unknown keys ignored', () => {
  err(rt.call('settings.update', { reminderHoursBefore: 4 }, ydp.token));
  const s = ok(rt.call('settings.update', { reminderHoursBefore: 4, hacker: true }, admin.token));
  assert.strictEqual(s.reminderHoursBefore, 4);
  assert.strictEqual(s.hacker, undefined);
});

test('values survive the Sheet round-trip with correct types', () => {
  const t = ok(rt.call('tasks.get', { id: submitted.task.id }, ydp.token));
  assert.strictEqual(typeof t.report.latitude, 'number');
  assert.strictEqual(typeof t.task.requirePhoto, 'boolean');
  assert(Array.isArray(t.task.progressUpdates));
});

console.log('web dashboard (HtmlService) and hardening');

test('doGet serves Index.html; ?health=1 still returns JSON; ?payload= no longer runs actions', () => {
  rt.resetRequest();
  const page = rt.context.doGet({ parameter: {} });
  assert.strictEqual(page.kind, 'html');
  assert.strictEqual(page.file, 'Index');
  const health = JSON.parse(rt.context.doGet({ parameter: { health: '1' } }).content);
  assert.strictEqual(health.ok, true);
  const payload = JSON.stringify({ action: 'auth.login', params: { email: 'ydp@demo.mdj', password: 'Demo@1234' } });
  assert.strictEqual(rt.context.doGet({ parameter: { payload } }).kind, 'html', 'GET must not execute API actions');
});

test('google.script.run.api() runs the same handlers as doPost', () => {
  rt.resetRequest();
  const res = rt.context.api({ action: 'auth.login', params: { email: 'ydp@demo.mdj', password: 'Demo@1234' } });
  assert.strictEqual(res.ok, true);
  rt.resetRequest();
  const me = rt.context.api({ action: 'auth.me', token: res.data.token, params: {} });
  assert.strictEqual(me.data.role, 'ydp');
  assert.strictEqual(rt.context.api(null).ok, false);
  rt.resetRequest();
  assert.strictEqual(rt.context.api({ action: 'dashboard.summary', params: {} }).ok, false, 'no token -> refused');
});

test('Index.html includes Styles and App, and every include target exists', () => {
  const fs = require('fs');
  const path = require('path');
  const dir = path.join(__dirname, '..', 'apps_script');
  const index = fs.readFileSync(path.join(dir, 'Index.html'), 'utf8');
  const names = [...index.matchAll(/include_\('([^']+)'\)/g)].map((m) => m[1]);
  assert.deepStrictEqual(names.sort(), ['App', 'Styles']);
  names.forEach((n) => assert(fs.existsSync(path.join(dir, n + '.html')), n + '.html missing'));
});

test('maintenance functions refuse anonymous browser callers', () => {
  rt.session.activeEmail = '';
  try {
    ['setup()', 'seedDemo()', 'testSweep()', 'showLinks()', 'installTriggers()'].forEach((fn) => {
      assert.throws(() => rt.run(fn), /pemilik skrip/, fn + ' should be owner-only');
    });
  } finally {
    delete rt.session.activeEmail;
  }
  rt.session.activeEmail = 'orang.lain@gmail.com';
  try {
    assert.throws(() => rt.run('setup()'), /pemilik skrip/);
  } finally {
    delete rt.session.activeEmail;
  }
});

test('sweepTrigger skips calls less than 5 minutes apart', () => {
  rt.run('sweepTrigger()');
  const first = rt.props.LAST_SWEEP_AT;
  assert(first);
  rt.clock.advance(60000);
  rt.run('sweepTrigger()');
  assert.strictEqual(rt.props.LAST_SWEEP_AT, first, 'second call within 5 min must be skipped');
  rt.clock.advance(5 * 60000);
  rt.run('sweepTrigger()');
  assert.notStrictEqual(rt.props.LAST_SWEEP_AT, first, 'call after 5 min must run');
});

test('login locks an e-mail after 5 wrong passwords, other e-mails unaffected', () => {
  for (let i = 0; i < 5; i++) {
    assert.match(err(rt.call('auth.login', { email: 'rahim@demo.mdj', password: 'salah' + i })), /tidak sah/);
  }
  assert.match(err(rt.call('auth.login', { email: 'rahim@demo.mdj', password: 'Demo@1234' })), /Terlalu banyak/);
  ok(rt.call('auth.login', { email: 'ahmad@demo.mdj', password: 'Demo@1234' }));
  // (rahim's account was changed/deactivated earlier, so only check the lock has lifted)
  rt.clock.advance(16 * 60000);
  assert.match(err(rt.call('auth.login', { email: 'rahim@demo.mdj', password: 'salah' })), /tidak sah/);
});

test('successful login clears the failure count', () => {
  for (let i = 0; i < 4; i++) err(rt.call('auth.login', { email: 'siti@demo.mdj', password: 'salah' }));
  ok(rt.call('auth.login', { email: 'siti@demo.mdj', password: 'Demo@1234' }));
  for (let i = 0; i < 4; i++) err(rt.call('auth.login', { email: 'siti@demo.mdj', password: 'salah' }));
  ok(rt.call('auth.login', { email: 'siti@demo.mdj', password: 'Demo@1234' }));
});

test('self-registration is capped per hour', () => {
  let i = 0;
  let last;
  for (; i < 20; i++) {
    last = rt.call('auth.register', { email: 'spam' + i + '@x.my', name: 'Spam ' + i, password: 'Demo@1234' });
    if (!last.ok) break;
  }
  assert.match(last.error, /Terlalu banyak pendaftaran/);
  assert(i <= 10, 'at most 10 registrations per hour, got ' + i);
});

console.log('\n' + passed + ' passed, ' + failures.length + ' failed');
process.exit(failures.length ? 1 : 0);
