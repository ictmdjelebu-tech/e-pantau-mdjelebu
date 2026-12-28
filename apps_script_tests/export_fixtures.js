// Runs the backend in the mock and saves real API responses to test/fixtures/,
// so the Dart model tests parse exactly what Apps Script returns.
// Run: node apps_script_tests/export_fixtures.js

const fs = require('fs');
const path = require('path');
const { createRuntime } = require('./gas_mock');

const rt = createRuntime({ quiet: true });
rt.clock.set('2026-10-26T02:00:00.000Z'); // Monday 10:00 MYT
rt.run('setup()');
rt.run('seedDemo()');

const ok = (res) => {
  if (!res.ok) throw new Error(res.error);
  return res.data;
};
const login = (email) => ok(rt.call('auth.login', { email, password: 'Demo@1234' }));
const ydp = login('ydp@demo.mdj');
const hou = login('ketua.jkp@demo.mdj');
const ahmad = login('ahmad@demo.mdj');

// One on-time report with an issue, one late task.
const task = ok(rt.call('tasks.list', { status: 'pending' }, ahmad.token)).find((t) => t.scheduledDate === '2026-10-26');
ok(rt.call('reports.submit', {
  taskId: task.id, condition: 'perlu_tindakan', notes: 'Paip sinki rosak.', latitude: 2.9407, longitude: 102.0707, accuracy: 9,
  photos: [{ base64: Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x78]).toString('base64'), name: 'a.jpg' }],
  issues: [{ title: 'Paip sinki rosak', severity: 'high' }],
}, ahmad.token));
const late = ok(rt.call('tasks.create', { title: 'Periksa longkang', assignedTo: ahmad.user.id, dueDate: new Date(rt.clock.now() - 60000).toISOString() }, hou.token));
ok(rt.call('system.runSweep', {}, rt.call('auth.login', { email: 'pentadbir@gmail.com', password: 'Admin@1234' }).data.token));
ok(rt.call('tasks.reschedule', { id: late.id, dueDate: new Date(rt.clock.now() + 86400000).toISOString(), reason: 'Mesyuarat rasmi' }, hou.token));
rt.clock.advance(2 * 86400000);
ok(rt.call('system.runSweep', {}, rt.call('auth.login', { email: 'pentadbir@gmail.com', password: 'Admin@1234' }).data.token));

const out = path.join(__dirname, '..', 'test', 'fixtures');
fs.mkdirSync(out, { recursive: true });
const save = (name, data) => fs.writeFileSync(path.join(out, name), JSON.stringify(data, null, 2));
save('login.json', ahmad);
save('task_detail.json', ok(rt.call('tasks.get', { id: task.id }, ydp.token)));
save('task_detail_late.json', ok(rt.call('tasks.get', { id: late.id }, ydp.token)));
save('tasks_list.json', ok(rt.call('tasks.list', {}, ahmad.token)));
save('schedules.json', ok(rt.call('schedules.list', {}, hou.token)));
save('sites.json', ok(rt.call('sites.list', {}, hou.token)));
save('dashboard.json', ok(rt.call('dashboard.summary', { from: '2026-10-01', to: '2026-10-31' }, ydp.token)));
save('settings.json', ok(rt.call('settings.get', {}, ydp.token)));
save('notifications.json', ok(rt.call('notifications.list', {}, ydp.token)));
console.log('Fixtures written to ' + out);
