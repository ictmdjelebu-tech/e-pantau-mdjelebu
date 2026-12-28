// e-PANTAU MDJ - Monitoring: schedules, tasks, reports, follow-up issues,
// the periodic sweep (task generation, reminders, late detection) and the YDP dashboard.
//
// Task status values:
//   pending    -> BELUM SELESAI (still within its deadline)
//   inProgress -> SEDANG DILAKSANA
//   completed  -> SELESAI (completedLate = true means it was submitted after the deadline)
//   late       -> LEWAT (deadline passed with no report)
//   cancelled  -> DIBATALKAN

const OPEN_STATUSES = ['pending', 'inProgress', 'late'];

function isoOrNull_(v) {
  if (!v) return null;
  const d = new Date(v);
  if (isNaN(d.getTime())) fail_('Tarikh tidak sah: ' + v);
  return d.toISOString();
}

function logChange_(entity, entityId, action, fromValue, toValue, reason, user) {
  db_('changes').insert({
    entity: entity,
    entityId: entityId,
    action: action,
    fromValue: fromValue == null ? '' : String(fromValue),
    toValue: toValue == null ? '' : String(toValue),
    reason: reason || '',
    byUserId: user ? user.id : 'system',
    byName: user ? user.name : 'Sistem',
  });
}

function progress_(task, status, notes, user) {
  return (task.progressUpdates || []).concat([
    { timestamp: nowIso_(), status: status, notes: notes || '', updatedBy: user ? user.id : 'system' },
  ]);
}

function distanceMeters_(lat1, lng1, lat2, lng2) {
  const R = 6371000;
  const toRad = (d) => (d * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a = Math.sin(dLat / 2) * Math.sin(dLat / 2) + Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) * Math.sin(dLng / 2);
  return Math.round(R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)));
}

// ======================================================================
// Schedules (Jadual pemantauan berkala)
// ======================================================================

function schedulesList_(p, user) {
  let rows = db_('schedules').where((s) => p.includeInactive || s.isActive);
  const unitId = user.role === ROLES.HOU ? user.unitId : p.unitId;
  if (unitId) rows = rows.filter((s) => s.unitId === unitId);
  return rows.sort((a, b) => String(a.title).localeCompare(String(b.title)));
}

function validateScheduleFields_(f) {
  if (['daily', 'weekly', 'monthly'].indexOf(f.frequency) === -1) fail_('Kekerapan tidak sah.');
  if (f.frequency === 'weekly') {
    f.daysOfWeek = (f.daysOfWeek || []).map(Number).filter((d) => d >= 1 && d <= 7);
    if (!f.daysOfWeek.length) fail_('Pilih sekurang-kurangnya satu hari pemantauan.');
  }
  if (f.frequency === 'monthly') {
    f.dayOfMonth = Math.min(31, Math.max(1, Number(f.dayOfMonth || 1)));
  }
  if (f.dueTime && !/^\d{2}:\d{2}$/.test(f.dueTime)) fail_('Masa tamat mesti dalam format HH:MM.');
  if (f.endDate && f.startDate && f.endDate < f.startDate) fail_('Tarikh tamat mesti selepas tarikh mula.');
}

function schedulesSave_(p, user) {
  required_(p, ['title', 'assignedTo', 'frequency', 'startDate']);
  const officer = db_('users').get(p.assignedTo);
  if (!officer || !officer.isActive) fail_('Pegawai tidak dijumpai atau tidak aktif.');
  const site = p.siteId ? db_('sites').get(p.siteId) : null;
  const unitId = (site && site.unitId) || p.unitId || officer.unitId;
  assertManageUnit_(user, unitId);
  if (user.role === ROLES.HOU && officer.unitId !== user.unitId) fail_('Pegawai mesti daripada jabatan anda.');

  const fields = pick_(p, ['title', 'category', 'description', 'siteId', 'frequency', 'daysOfWeek', 'dayOfMonth', 'dueTime', 'startDate', 'endDate', 'requirePhoto', 'minPhotos', 'requireGps', 'priority', 'isActive']);
  Object.assign(fields, {
    siteName: site ? site.name : p.siteName || '',
    unitId: unitId,
    assignedTo: officer.id,
    assignedToName: officer.name,
  });
  if (!fields.dueTime) fields.dueTime = getSettings_().defaultDueTime;
  if (fields.requirePhoto === undefined) fields.requirePhoto = true;
  if (fields.requireGps === undefined) fields.requireGps = true;
  if (!fields.minPhotos) fields.minPhotos = fields.requirePhoto ? 1 : 0;
  validateScheduleFields_(fields);

  let schedule;
  if (p.id) {
    const before = db_('schedules').get(p.id);
    if (!before) fail_('Jadual tidak dijumpai.');
    assertManageUnit_(user, before.unitId);
    const previousOfficer = before.assignedTo;
    schedule = db_('schedules').update(p.id, fields);
    if (previousOfficer !== schedule.assignedTo) {
      logChange_('schedule', schedule.id, 'reassign', before.assignedToName, schedule.assignedToName, p.reason || 'Kemas kini jadual', user);
    }
    resyncFutureTasks_(schedule, previousOfficer);
  } else {
    if (fields.isActive === undefined) fields.isActive = true;
    fields.createdBy = user.id;
    fields.createdByName = user.name;
    schedule = db_('schedules').insert(fields);
  }
  const generated = schedule.isActive ? generateTasks_([schedule], getSettings_()) : 0;
  return Object.assign({}, schedule, { generated: generated });
}

function schedulesDelete_(p, user) {
  const schedule = db_('schedules').get(p.id);
  if (!schedule) fail_('Jadual tidak dijumpai.');
  assertManageUnit_(user, schedule.unitId);
  db_('schedules').update(p.id, { isActive: false });
  const now = nowIso_();
  db_('tasks')
    .where((t) => t.scheduleId === schedule.id && t.status === 'pending' && t.startAt > now)
    .forEach((t) => db_('tasks').update(t.id, { status: 'cancelled', completionNotes: 'Jadual dihentikan' }));
  logChange_('schedule', schedule.id, 'deactivate', '', '', p.reason || '', user);
  return true;
}

function scheduleOccursOn_(s, ymd) {
  if (s.startDate && ymd < s.startDate) return false;
  if (s.endDate && ymd > s.endDate) return false;
  switch (s.frequency) {
    case 'daily':
      return true;
    case 'weekly':
      return (s.daysOfWeek || []).map(Number).indexOf(isoWeekday_(ymd)) !== -1;
    case 'monthly': {
      const y = Number(ymd.substring(0, 4));
      const m = Number(ymd.substring(5, 7));
      const lastDay = new Date(Date.UTC(y, m, 0)).getUTCDate();
      return Number(ymd.substring(8, 10)) === Math.min(Number(s.dayOfMonth || 1), lastDay);
    }
    default:
      return false;
  }
}

function scheduleTaskId_(scheduleId, ymd) {
  return scheduleId + '_' + ymd.replace(/-/g, '');
}

function taskFieldsFromSchedule_(s, ymd, settings) {
  return {
    source: 'schedule',
    scheduleId: s.id,
    title: s.title,
    category: s.category || '',
    description: s.description || '',
    siteId: s.siteId || '',
    siteName: s.siteName || '',
    locationDescription: s.siteName || '',
    unitId: s.unitId,
    assignedTo: s.assignedTo,
    assignedToName: s.assignedToName,
    assignedBy: s.createdBy || '',
    assignedByName: s.createdByName || 'Sistem',
    assignedByRole: '',
    priority: s.priority || 'medium',
    taskType: 'inspection',
    scheduledDate: ymd,
    startAt: localDateTime_(ymd, '00:00').toISOString(),
    dueDate: localDateTime_(ymd, s.dueTime || settings.defaultDueTime).toISOString(),
    requirePhoto: s.requirePhoto,
    minPhotos: s.minPhotos || 0,
    requireGps: s.requireGps,
  };
}

// Creates any missing task instances for the given schedules (all active ones if null)
// from two days ago up to `generateDaysAhead` days ahead. Task ids are deterministic
// (scheduleId_yyyymmdd) so running this repeatedly never creates duplicates.
function generateTasks_(schedules, settings) {
  const list = schedules || db_('schedules').where((s) => s.isActive);
  const tasks = db_('tasks');
  const today = todayYmd_();
  const ahead = Number(settings.generateDaysAhead || 7);
  const toInsert = [];
  list.forEach((s) => {
    if (!s.isActive) return;
    for (let d = -2; d <= ahead; d++) {
      const ymd = addDaysYmd_(today, d);
      if (!scheduleOccursOn_(s, ymd)) continue;
      const id = scheduleTaskId_(s.id, ymd);
      if (tasks.get(id)) continue;
      const fields = taskFieldsFromSchedule_(s, ymd, settings);
      // Never create an occurrence whose deadline passed before the schedule existed.
      if (s.createdAt && fields.dueDate < s.createdAt) continue;
      toInsert.push(Object.assign(fields, { id: id, status: 'pending', progressUpdates: [], attachments: [] }));
    }
  });
  tasks.insertMany(toInsert);
  return toInsert.length;
}

// After a schedule is edited, bring its not-yet-started pending tasks in line with it.
function resyncFutureTasks_(schedule, previousOfficer) {
  const settings = getSettings_();
  const now = nowIso_();
  db_('tasks')
    .where((t) => t.scheduleId === schedule.id && t.status === 'pending' && t.dueDate > now)
    .forEach((t) => {
      if (!schedule.isActive || !scheduleOccursOn_(schedule, t.scheduledDate)) {
        db_('tasks').update(t.id, { status: 'cancelled', completionNotes: 'Jadual dikemas kini' });
        return;
      }
      const fields = taskFieldsFromSchedule_(schedule, t.scheduledDate, settings);
      // Keep one-off reassignments (e.g. officer on leave) made directly on the task.
      if (t.assignedTo !== previousOfficer) {
        delete fields.assignedTo;
        delete fields.assignedToName;
      }
      delete fields.assignedBy;
      delete fields.assignedByName;
      db_('tasks').update(t.id, fields);
    });
}

// ======================================================================
// Tasks (Tugasan)
// ======================================================================

function inTaskScope_(t, user) {
  if (seesAllUnits_(user)) return true;
  if (user.role === ROLES.HOU) return t.unitId === user.unitId || t.assignedTo === user.id;
  return t.assignedTo === user.id;
}

function getTaskForUser_(id, user) {
  const t = db_('tasks').get(id);
  if (!t || !inTaskScope_(t, user)) fail_('Tugasan tidak dijumpai.');
  return t;
}

function tasksList_(p, user) {
  let rows = db_('tasks').where((t) => inTaskScope_(t, user));
  if (p.assignedTo) rows = rows.filter((t) => t.assignedTo === p.assignedTo);
  if (p.assignedBy) rows = rows.filter((t) => t.assignedBy === p.assignedBy);
  if (p.unitId) rows = rows.filter((t) => t.unitId === p.unitId);
  if (p.siteId) rows = rows.filter((t) => t.siteId === p.siteId);
  if (p.source) rows = rows.filter((t) => t.source === p.source);
  if (p.status) {
    const statuses = [].concat(p.status);
    rows = rows.filter((t) => statuses.indexOf(t.status) !== -1);
  }
  if (p.from) {
    const fromIso = localDateTime_(p.from, '00:00').toISOString();
    rows = rows.filter((t) => !t.dueDate || t.dueDate >= fromIso);
  }
  if (p.to) {
    const toIso = localDateTime_(addDaysYmd_(p.to, 1), '00:00').toISOString();
    rows = rows.filter((t) => !t.dueDate || t.dueDate < toIso);
  }
  if (p.openOnly) rows = rows.filter((t) => OPEN_STATUSES.indexOf(t.status) !== -1);
  rows.sort((a, b) => String(b.dueDate || b.createdAt).localeCompare(String(a.dueDate || a.createdAt)));
  return rows.slice(0, p.limit || 500);
}

function tasksGet_(p, user) {
  const task = getTaskForUser_(p.id, user);
  return {
    task: task,
    report: task.reportId ? db_('reports').get(task.reportId) : null,
    issues: db_('issues').where((i) => i.taskId === task.id),
    changes: db_('changes')
      .where((c) => c.entity === 'task' && c.entityId === task.id)
      .sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt))),
  };
}

function tasksCreate_(p, user) {
  required_(p, ['title', 'assignedTo', 'dueDate']);
  const officer = db_('users').get(p.assignedTo);
  if (!officer || !officer.isActive) fail_('Pegawai tidak dijumpai atau tidak aktif.');
  if (user.role === ROLES.HOU && officer.unitId !== user.unitId) fail_('Pegawai mesti daripada jabatan anda.');
  const site = p.siteId ? db_('sites').get(p.siteId) : null;
  const dueDate = isoOrNull_(p.dueDate);
  const isYdp = user.role === ROLES.YDP;
  const rec = db_('tasks').insert({
    source: 'directive',
    title: String(p.title).trim(),
    category: p.category || (isYdp ? 'Arahan Khas YDP' : ''),
    description: p.description || '',
    siteId: site ? site.id : '',
    siteName: site ? site.name : '',
    locationDescription: p.locationDescription || (site ? site.name : ''),
    unitId: officer.unitId || (site && site.unitId) || '',
    assignedTo: officer.id,
    assignedToName: officer.name,
    assignedBy: user.id,
    assignedByName: user.name,
    assignedByRole: user.role,
    priority: p.priority || (isYdp ? 'high' : 'medium'),
    taskType: p.taskType || 'general',
    status: 'pending',
    scheduledDate: ymd_(new Date(dueDate)),
    startAt: nowIso_(),
    dueDate: dueDate,
    requirePhoto: !!p.requirePhoto,
    minPhotos: p.requirePhoto ? Math.max(1, Number(p.minPhotos || 1)) : 0,
    requireGps: p.requireGps === undefined ? !!p.requirePhoto : !!p.requireGps,
    progressUpdates: [],
    attachments: p.attachments || [],
  });
  notify_(
    officer.id,
    isYdp ? 'Arahan Khas YDP' : 'Tugasan Baharu',
    user.name + ' memberi tugasan: ' + rec.title + ' (tarikh akhir ' + formatMy_(rec.dueDate) + ')',
    rec.taskType === 'locationCheckIn' ? 'locationReminder' : 'taskAssigned',
    rec.id,
    { email: true }
  );
  return rec;
}

function assertAssignee_(task, user) {
  if (task.assignedTo !== user.id) fail_('Hanya pegawai yang ditugaskan boleh mengemas kini tugasan ini.');
  if (task.status === 'completed' || task.status === 'cancelled') fail_('Tugasan ini telah ditutup.');
}

// A Thursday inspection done on Monday must not count, so work can only start once the task opens.
function assertOpenNow_(task) {
  if (task.startAt && task.startAt > nowIso_()) {
    fail_('Tugasan ini hanya boleh dilaksanakan mulai ' + formatMy_(task.startAt) + '.');
  }
}

function tasksUpdateStatus_(p, user) {
  required_(p, ['id', 'status']);
  const task = getTaskForUser_(p.id, user);
  assertAssignee_(task, user);
  if (['inProgress', 'completed'].indexOf(p.status) === -1) fail_('Status tidak sah.');
  assertOpenNow_(task);
  if (p.status === 'completed' && task.requirePhoto) {
    fail_('Tugasan ini memerlukan laporan bergambar. Sila gunakan butang MULA PEMANTAUAN.');
  }
  const now = nowIso_();
  const patch = { status: p.status, progressUpdates: progress_(task, p.status, p.notes, user) };
  if (p.status === 'completed') {
    patch.completedAt = now;
    patch.completedLate = !!task.dueDate && now > task.dueDate;
    patch.completionNotes = p.notes || '';
  }
  const updated = db_('tasks').update(task.id, patch);
  if (p.status === 'completed' && task.assignedBy && task.assignedBy !== user.id) {
    notify_(task.assignedBy, 'Tugasan Selesai', user.name + ' telah menyelesaikan: ' + task.title, 'taskCompleted', task.id);
  }
  return updated;
}

function tasksAddProgress_(p, user) {
  required_(p, ['id', 'notes']);
  const task = getTaskForUser_(p.id, user);
  assertAssignee_(task, user);
  return db_('tasks').update(task.id, { progressUpdates: progress_(task, p.status || task.status, p.notes, user) });
}

function managedTask_(id, user) {
  const task = db_('tasks').get(id);
  if (!task) fail_('Tugasan tidak dijumpai.');
  assertManageUnit_(user, task.unitId);
  return task;
}

function tasksReassign_(p, user) {
  required_(p, ['id', 'assignedTo', 'reason']);
  const task = managedTask_(p.id, user);
  if (OPEN_STATUSES.indexOf(task.status) === -1) fail_('Hanya tugasan yang belum selesai boleh ditukar pegawai.');
  const officer = db_('users').get(p.assignedTo);
  if (!officer || !officer.isActive) fail_('Pegawai tidak dijumpai atau tidak aktif.');
  if (user.role === ROLES.HOU && officer.unitId !== user.unitId) fail_('Pegawai mesti daripada jabatan anda.');
  const previous = { id: task.assignedTo, name: task.assignedToName };
  const updated = db_('tasks').update(task.id, {
    assignedTo: officer.id,
    assignedToName: officer.name,
    reminderSentAt: null,
    progressUpdates: progress_(task, task.status, 'Pegawai ditukar kepada ' + officer.name + '. Sebab: ' + p.reason, user),
  });
  logChange_('task', task.id, 'reassign', previous.name, officer.name, p.reason, user);
  notify_(officer.id, 'Tugasan Diserahkan Kepada Anda', task.title + ' (tarikh akhir ' + formatMy_(task.dueDate) + ')', 'taskAssigned', task.id, { email: true });
  if (previous.id !== officer.id) {
    notify_(previous.id, 'Tugasan Ditukar Pegawai', task.title + ' telah diserahkan kepada ' + officer.name + '.', 'announcement', task.id, { email: true });
  }
  return updated;
}

function tasksReschedule_(p, user) {
  required_(p, ['id', 'dueDate', 'reason']);
  const task = managedTask_(p.id, user);
  if (OPEN_STATUSES.indexOf(task.status) === -1) fail_('Hanya tugasan yang belum selesai boleh dijadualkan semula.');
  const dueDate = isoOrNull_(p.dueDate);
  if (dueDate <= nowIso_()) fail_('Tarikh akhir baharu mesti pada masa hadapan.');
  const updated = db_('tasks').update(task.id, {
    dueDate: dueDate,
    status: task.status === 'late' ? 'pending' : task.status,
    reminderSentAt: null,
    lateNotifiedAt: null,
    progressUpdates: progress_(task, task.status, 'Dijadualkan semula ke ' + formatMy_(dueDate) + '. Sebab: ' + p.reason, user),
  });
  logChange_('task', task.id, 'reschedule', formatMy_(task.dueDate), formatMy_(dueDate), p.reason, user);
  notify_(task.assignedTo, 'Tugasan Dijadualkan Semula', task.title + ' - tarikh akhir baharu ' + formatMy_(dueDate), 'taskDue', task.id, { email: true });
  return updated;
}

function tasksCancel_(p, user) {
  required_(p, ['id', 'reason']);
  const task = managedTask_(p.id, user);
  if (OPEN_STATUSES.indexOf(task.status) === -1) fail_('Tugasan ini telah ditutup.');
  const updated = db_('tasks').update(task.id, {
    status: 'cancelled',
    completionNotes: p.reason,
    progressUpdates: progress_(task, 'cancelled', 'Dibatalkan. Sebab: ' + p.reason, user),
  });
  logChange_('task', task.id, 'cancel', task.status, 'cancelled', p.reason, user);
  notify_(task.assignedTo, 'Tugasan Dibatalkan', task.title + ' - ' + p.reason, 'announcement', task.id, { email: true });
  return updated;
}

function tasksDelete_(p) {
  db_('tasks').remove(p.id);
  return true;
}

// ======================================================================
// Reports (Laporan pemeriksaan)
// ======================================================================

function reportsSubmit_(p, user) {
  required_(p, ['taskId', 'condition']);
  const task = getTaskForUser_(p.taskId, user);
  assertAssignee_(task, user);
  assertOpenNow_(task);
  const settings = getSettings_();
  const hasGps = p.latitude !== undefined && p.latitude !== null && p.longitude !== undefined && p.longitude !== null;
  if (task.requireGps && !hasGps) fail_('Lokasi GPS diperlukan. Sila benarkan akses lokasi.');
  if (p.isMocked && !settings.allowMockLocations) fail_('Lokasi palsu (mock GPS) dikesan. Laporan tidak boleh dihantar.');
  const photos = p.photos || [];
  const minPhotos = task.requirePhoto ? Math.max(1, Number(task.minPhotos || 1)) : 0;
  if (photos.length < minPhotos) fail_('Sila ambil sekurang-kurangnya ' + minPhotos + ' gambar.');

  const site = task.siteId ? db_('sites').get(task.siteId) : null;
  let distance = null;
  let within = null;
  if (site && site.latitude !== null && site.longitude !== null && hasGps) {
    distance = distanceMeters_(Number(p.latitude), Number(p.longitude), site.latitude, site.longitude);
    within = distance <= Number(site.radiusMeters || settings.defaultSiteRadiusMeters);
  }

  const urls = photos.map((ph, i) => (ph && ph.url ? assertPhotoUrl_(ph.url) : saveBase64Photo_(ph, task.id + '_' + (i + 1))));
  const now = nowIso_();
  const late = !!task.dueDate && now > task.dueDate;
  const issuesIn = (p.issues || []).filter((i) => i && i.title);

  const report = db_('reports').insert({
    taskId: task.id,
    scheduleId: task.scheduleId || '',
    siteId: task.siteId || '',
    siteName: task.siteName || task.locationDescription || '',
    unitId: task.unitId,
    officerId: user.id,
    officerName: user.name,
    startedAt: isoOrNull_(p.startedAt),
    submittedAt: now,
    latitude: hasGps ? Number(p.latitude) : null,
    longitude: hasGps ? Number(p.longitude) : null,
    accuracy: p.accuracy == null ? null : Number(p.accuracy),
    isMocked: !!p.isMocked,
    address: p.address || '',
    distanceMeters: distance,
    withinRadius: within,
    condition: p.condition,
    notes: p.notes || '',
    photos: urls,
    issueCount: issuesIn.length,
    submittedLate: late,
  });

  const issues = issuesIn.map((i, idx) =>
    db_('issues').insert({
      title: String(i.title).trim(),
      description: i.description || '',
      severity: i.severity || 'medium',
      status: 'open',
      taskId: task.id,
      reportId: report.id,
      siteId: task.siteId || '',
      siteName: report.siteName,
      unitId: task.unitId,
      reportedBy: user.id,
      reportedByName: user.name,
      photoUrl: i.photo ? saveBase64Photo_(i.photo, 'ISU_' + task.id + '_' + (idx + 1)) : photoUrlOrNull_(i.photoUrl) || (urls[0] || null),
      actions: [],
    })
  );

  const updatedTask = db_('tasks').update(task.id, {
    status: 'completed',
    completedAt: now,
    completedLate: late,
    completionNotes: p.notes || '',
    reportId: report.id,
    progressUpdates: progress_(task, 'completed', 'Laporan pemantauan dihantar' + (late ? ' (lewat)' : ''), user),
  });

  if (task.assignedBy && task.assignedBy !== user.id) {
    notify_(task.assignedBy, 'Laporan Pemantauan Dihantar', user.name + ': ' + task.title + (late ? ' (LEWAT)' : ''), 'taskCompleted', task.id);
  }
  if (issues.length) {
    const heads = usersByRole_(ROLES.HOU, task.unitId).map((u) => u.id);
    notifyMany_(heads, 'Isu Susulan Baharu', issues.length + ' isu dilaporkan di ' + (report.siteName || task.title) + ' oleh ' + user.name, 'issueReported', task.id, { email: true });
  }
  return { report: report, task: updatedTask, issues: issues };
}

function reportsList_(p, user) {
  let rows = db_('reports').all();
  if (seesAllUnits_(user)) {
    // all
  } else if (user.role === ROLES.HOU) {
    rows = rows.filter((r) => r.unitId === user.unitId || r.officerId === user.id);
  } else {
    rows = rows.filter((r) => r.officerId === user.id);
  }
  if (p.taskId) rows = rows.filter((r) => r.taskId === p.taskId);
  if (p.siteId) rows = rows.filter((r) => r.siteId === p.siteId);
  if (p.officerId) rows = rows.filter((r) => r.officerId === p.officerId);
  if (p.unitId) rows = rows.filter((r) => r.unitId === p.unitId);
  if (p.from) rows = rows.filter((r) => r.submittedAt >= localDateTime_(p.from, '00:00').toISOString());
  if (p.to) rows = rows.filter((r) => r.submittedAt < localDateTime_(addDaysYmd_(p.to, 1), '00:00').toISOString());
  return rows.sort((a, b) => String(b.submittedAt).localeCompare(String(a.submittedAt))).slice(0, p.limit || 200);
}

// ======================================================================
// Issues (Isu susulan)
// ======================================================================

function inIssueScope_(i, user) {
  if (seesAllUnits_(user)) return true;
  if (user.role === ROLES.HOU) return i.unitId === user.unitId || i.assignedTo === user.id;
  return i.reportedBy === user.id || i.assignedTo === user.id;
}

function issuesList_(p, user) {
  let rows = db_('issues').where((i) => inIssueScope_(i, user));
  if (p.status) {
    const statuses = [].concat(p.status);
    rows = rows.filter((i) => statuses.indexOf(i.status) !== -1);
  }
  if (p.unitId) rows = rows.filter((i) => i.unitId === p.unitId);
  if (p.siteId) rows = rows.filter((i) => i.siteId === p.siteId);
  if (p.taskId) rows = rows.filter((i) => i.taskId === p.taskId);
  return rows.sort((a, b) => String(b.createdAt).localeCompare(String(a.createdAt))).slice(0, p.limit || 300);
}

function issuesCreate_(p, user) {
  required_(p, ['title']);
  const task = p.taskId ? getTaskForUser_(p.taskId, user) : null;
  const site = p.siteId ? db_('sites').get(p.siteId) : task && task.siteId ? db_('sites').get(task.siteId) : null;
  const unitId = (task && task.unitId) || (site && site.unitId) || p.unitId || user.unitId || '';
  const rec = db_('issues').insert({
    title: String(p.title).trim(),
    description: p.description || '',
    severity: p.severity || 'medium',
    status: 'open',
    taskId: task ? task.id : '',
    reportId: task ? task.reportId || '' : '',
    siteId: site ? site.id : '',
    siteName: site ? site.name : (task && task.siteName) || p.siteName || '',
    unitId: unitId,
    reportedBy: user.id,
    reportedByName: user.name,
    photoUrl: p.photo ? saveBase64Photo_(p.photo, 'ISU') : photoUrlOrNull_(p.photoUrl),
    actions: [],
  });
  notifyMany_(usersByRole_(ROLES.HOU, unitId).map((u) => u.id), 'Isu Susulan Baharu', rec.title + ' - dilaporkan oleh ' + user.name, 'issueReported', rec.id, { email: true });
  return rec;
}

function issuesUpdate_(p, user) {
  required_(p, ['id']);
  const issue = db_('issues').get(p.id);
  if (!issue || !inIssueScope_(issue, user)) fail_('Isu tidak dijumpai.');
  const isManagerHere = canManageUnit_(user, issue.unitId);
  if (!isManagerHere && issue.assignedTo !== user.id) fail_('Hanya ketua jabatan atau pegawai bertanggungjawab boleh mengemas kini isu ini.');
  if (p.status && ['open', 'inProgress', 'resolved'].indexOf(p.status) === -1) fail_('Status isu tidak sah.');

  const patch = {};
  const notes = [];
  if (p.assignedTo !== undefined && isManagerHere && p.assignedTo !== issue.assignedTo) {
    const assignee = p.assignedTo ? db_('users').get(p.assignedTo) : null;
    patch.assignedTo = assignee ? assignee.id : '';
    patch.assignedToName = assignee ? assignee.name : '';
    notes.push('Diserahkan kepada ' + (assignee ? assignee.name : '-'));
    if (assignee) notify_(assignee.id, 'Isu Susulan Diserahkan', issue.title + ' (' + (issue.siteName || '-') + ')', 'issueReported', issue.id, { email: true });
  }
  if (p.severity && isManagerHere) patch.severity = p.severity;
  if (p.status && p.status !== issue.status) {
    patch.status = p.status;
    if (p.status === 'resolved') {
      patch.resolvedAt = nowIso_();
      patch.resolvedBy = user.name;
    } else {
      patch.resolvedAt = null;
      patch.resolvedBy = null;
    }
    if (issue.reportedBy && issue.reportedBy !== user.id) {
      notify_(issue.reportedBy, 'Status Isu Dikemas Kini', issue.title + ': ' + issueStatusLabel_(p.status), 'issueUpdated', issue.id, { email: true });
    }
  }
  if (p.note) notes.push(p.note);
  patch.actions = (issue.actions || []).concat([
    { at: nowIso_(), by: user.id, byName: user.name, status: patch.status || issue.status, note: notes.join(' - ') },
  ]);
  return db_('issues').update(issue.id, patch);
}

function issueStatusLabel_(s) {
  return { open: 'BELUM DIAMBIL TINDAKAN', inProgress: 'DALAM TINDAKAN', resolved: 'SELESAI' }[s] || s;
}

// ======================================================================
// Sweep - runs every 15 minutes from a time-driven trigger
// ======================================================================

// Public so the time trigger can call it, which also lets any browser call it through
// google.script.run. Skip runs that come sooner than 5 minutes after the last one so
// repeated outside calls cannot burn quota; the real trigger fires every 15 minutes.
const SWEEP_MIN_GAP_MS = 5 * 60000;

function sweepTrigger() {
  const lock = LockService.getScriptLock();
  if (!lock.tryLock(120000)) return;
  try {
    const props = PropertiesService.getScriptProperties();
    const last = Number(props.getProperty('LAST_SWEEP_AT') || 0);
    if (Date.now() - last < SWEEP_MIN_GAP_MS) return;
    props.setProperty('LAST_SWEEP_AT', String(Date.now()));
    try {
      runSweep_();
    } catch (e) {
      reportFailure_('Semakan berkala 15 minit', e);
      throw e; // also shows as failed in Executions
    }
  } finally {
    lock.releaseLock();
  }
}

function runSweep_() {
  const settings = getSettings_();
  const generated = generateTasks_(null, settings);
  const now = new Date();
  const nowStr = now.toISOString();
  const reminderMs = Number(settings.reminderHoursBefore || 2) * 3600000;
  let reminders = 0;
  const newlyLate = [];
  const patches = {}; // saved in one write below

  db_('tasks')
    .where((t) => (t.status === 'pending' || t.status === 'inProgress') && t.dueDate)
    .forEach((t) => {
      const due = new Date(t.dueDate);
      if (due <= now) {
        patches[t.id] = {
          status: 'late',
          lateNotifiedAt: nowStr,
          progressUpdates: progress_(t, 'late', 'Tarikh akhir tamat tanpa laporan', null),
        };
        newlyLate.push(t);
      } else if (!t.reminderSentAt && due - now <= reminderMs && (!t.startAt || new Date(t.startAt) <= now)) {
        notify_(t.assignedTo, 'Peringatan: Tugasan Hampir Tamat Tempoh', t.title + ' perlu diselesaikan sebelum ' + formatMy_(t.dueDate) + '.', 'taskDue', t.id);
        patches[t.id] = { reminderSentAt: nowStr };
        reminders++;
      }
    });
  db_('tasks').updateMany(patches);

  if (newlyLate.length) notifyLate_(newlyLate, settings);

  // Once-a-day jobs, by Malaysian clock hour (the sweep runs every 15 minutes).
  const hour = Number(Utilities.formatDate(now, TZ, 'HH'));
  let daily = null;
  if (hour === 2) {
    daily = runDailyOnce_('MAINT', () => {
      cleanupSessions_();
      return archiveOldRows_();
    });
  } else if (hour === 7) {
    daily = runDailyOnce_('DIGEST', () => sendDailyDigest_());
  }
  return { generated: generated, reminders: reminders, late: newlyLate.length, daily: daily, at: nowStr };
}

// Officer gets a notice per task. Heads of unit, YDP and the person who issued the
// task get one notice per task (or a single summary if there are many), plus one
// e-mail per recipient per sweep to stay within the MailApp daily quota.
function notifyLate_(lateTasks, settings) {
  const ydps = usersByRole_(ROLES.YDP, null);
  const byRecipient = {};
  const add = (userId, task) => {
    if (!userId) return;
    (byRecipient[userId] = byRecipient[userId] || []).push(task);
  };

  const byOfficer = {};
  lateTasks.forEach((t) => {
    notify_(t.assignedTo, 'Tugasan LEWAT', t.title + ' tidak dilaksanakan dalam tempoh (' + formatMy_(t.dueDate) + '). Sila hantar laporan segera.', 'taskLate', t.id);
    (byOfficer[t.assignedTo] = byOfficer[t.assignedTo] || []).push(t);
    usersByRole_(ROLES.HOU, t.unitId).forEach((u) => add(u.id, t));
    ydps.forEach((u) => add(u.id, t));
    if (t.assignedBy && t.assignedBy !== t.assignedTo) add(t.assignedBy, t);
  });

  Object.keys(byRecipient).forEach((userId) => {
    const tasks = byRecipient[userId].filter((t, i, arr) => arr.indexOf(t) === i);
    if (tasks.length <= 3) {
      tasks.forEach((t) =>
        notify_(userId, 'NOTIFIKASI KELEWATAN PEMANTAUAN', t.title + ' - ' + t.assignedToName + ' (tarikh akhir ' + formatMy_(t.dueDate) + '). Status: BELUM DILAKSANAKAN.', 'taskLate', t.id)
      );
    } else {
      notify_(userId, 'NOTIFIKASI KELEWATAN PEMANTAUAN', tasks.length + ' tugasan tidak dilaksanakan dalam tempoh yang ditetapkan. Sila semak dashboard.', 'taskLate', null);
    }
    if (settings.emailNotifications) sendLateEmail_(db_('users').get(userId), tasks);
  });

  // One e-mail per officer per sweep, listing all their newly late tasks.
  if (settings.emailNotifications) {
    Object.keys(byOfficer).forEach((userId) => {
      const tasks = byOfficer[userId];
      emailNotice_(
        db_('users').get(userId),
        tasks.length === 1 ? 'Tugasan LEWAT' : tasks.length + ' tugasan LEWAT',
        tasks.map((t) => t.title + ' (tarikh akhir ' + formatMy_(t.dueDate) + ')').join('; ') + '. Sila hantar laporan segera.'
      );
    });
  }
}

function sendLateEmail_(recipient, tasks) {
  if (!recipient || !recipient.email || !recipient.isActive) return;
  try {
    const units = {};
    db_('units').all().forEach((u) => (units[u.id] = u.name));
    const rows = tasks
      .map(
        (t) =>
          '<tr><td style="padding:6px;border:1px solid #ddd">' + escapeHtml_(t.title) + '<br><small>' + escapeHtml_(t.siteName || t.locationDescription || '') + '</small></td>' +
          '<td style="padding:6px;border:1px solid #ddd">' + escapeHtml_(t.assignedToName) + '</td>' +
          '<td style="padding:6px;border:1px solid #ddd">' + escapeHtml_(units[t.unitId] || '-') + '</td>' +
          '<td style="padding:6px;border:1px solid #ddd">' + formatMy_(t.dueDate) + '</td></tr>'
      )
      .join('');
    const html =
      '<h2 style="color:#b00020;margin:0 0 8px">NOTIFIKASI KELEWATAN PEMANTAUAN</h2>' +
      greeting_(recipient) +
      '<p>Tugasan berikut <b>tidak dilaksanakan dalam tempoh yang ditetapkan</b>. Status: <b>BELUM DILAKSANAKAN</b>.</p>' +
      '<table style="border-collapse:collapse"><tr style="background:#f3f3f3">' +
      '<th style="padding:6px;border:1px solid #ddd;text-align:left">Tugasan</th><th style="padding:6px;border:1px solid #ddd;text-align:left">Pegawai</th>' +
      '<th style="padding:6px;border:1px solid #ddd;text-align:left">Jabatan</th><th style="padding:6px;border:1px solid #ddd;text-align:left">Tarikh akhir</th></tr>' +
      rows + '</table><p>Sila ambil tindakan sewajarnya.</p>';
    sendMail_(recipient.email, tasks.length + ' tugasan lewat dilaksanakan', html);
  } catch (e) {
    console.error('sendLateEmail_', e);
  }
}

function escapeHtml_(s) {
  return String(s == null ? '' : s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
}

function cleanupSessions_() {
  const now = nowIso_();
  db_('sessions')
    .where((s) => s.expiresAt < now)
    .map((s) => s.id)
    .forEach((id) => db_('sessions').remove(id));
}

// ======================================================================
// Dashboard YDP
// ======================================================================

function classifyTask_(t) {
  if (t.status === 'cancelled') return 'cancelled';
  if (t.status === 'completed') return t.completedLate ? 'completedLate' : 'onTime';
  if (t.status === 'late') return 'late';
  return 'pending';
}

function orDefault_(v, d) {
  return v === null || v === undefined ? d : v;
}

function emptyCounts_() {
  return { total: 0, onTime: 0, completedLate: 0, pending: 0, late: 0, cancelled: 0, complianceRate: null };
}

function addCount_(c, cls) {
  c[cls]++;
  if (cls !== 'cancelled') c.total++;
}

function finishCounts_(c) {
  c.complianceRate = c.total ? Math.round((c.onTime / c.total) * 1000) / 10 : null;
  return c;
}

function dashboardSummary_(p, user) {
  const today = todayYmd_();
  const from = p.from || today.substring(0, 8) + '01';
  const to = p.to || today;
  const unitScope = user.role === ROLES.HOU ? user.unitId : p.unitId || null;
  const now = nowIso_();
  const fromIso = localDateTime_(from, '00:00').toISOString();
  const toIso = localDateTime_(addDaysYmd_(to, 1), '00:00').toISOString();

  const unitNames = {};
  db_('units').all().forEach((u) => (unitNames[u.id] = u.name));

  // Tasks due in the period that have already opened (future occurrences are not counted yet).
  const tasks = db_('tasks').where(
    (t) => t.dueDate && t.dueDate >= fromIso && t.dueDate < toIso && (t.startAt || t.createdAt) <= now && (!unitScope || t.unitId === unitScope)
  );

  const totals = emptyCounts_();
  const byUnit = {};
  const byOfficer = {};
  const byDay = {};
  const bySite = {};
  const directives = emptyCounts_();

  tasks.forEach((t) => {
    const cls = classifyTask_(t);
    addCount_(totals, cls);
    addCount_((byUnit[t.unitId] = byUnit[t.unitId] || Object.assign(emptyCounts_(), { unitId: t.unitId, unitName: unitNames[t.unitId] || '-' })), cls);
    addCount_((byOfficer[t.assignedTo] = byOfficer[t.assignedTo] || Object.assign(emptyCounts_(), { userId: t.assignedTo, name: t.assignedToName, unitId: t.unitId, unitName: unitNames[t.unitId] || '-' })), cls);
    const day = ymd_(new Date(t.dueDate));
    addCount_((byDay[day] = byDay[day] || Object.assign(emptyCounts_(), { date: day })), cls);
    if (t.source === 'directive' && t.assignedByRole === ROLES.YDP) addCount_(directives, cls);
    if (t.siteId && (cls === 'late' || cls === 'completedLate')) {
      const s = (bySite[t.siteId] = bySite[t.siteId] || { siteId: t.siteId, siteName: t.siteName, missed: 0, completedLate: 0 });
      if (cls === 'late') s.missed++;
      else s.completedLate++;
    }
  });

  const dueSoonLimit = new Date(Date.now() + 86400000).toISOString();
  const dueSoon = db_('tasks')
    .where((t) => (t.status === 'pending' || t.status === 'inProgress') && t.dueDate >= now && t.dueDate <= dueSoonLimit && (!unitScope || t.unitId === unitScope))
    .sort((a, b) => String(a.dueDate).localeCompare(String(b.dueDate)))
    .slice(0, 30);

  const issues = db_('issues').where((i) => !unitScope || i.unitId === unitScope);
  const sevRank = { high: 0, medium: 1, low: 2 };
  const openIssues = issues
    .filter((i) => i.status !== 'resolved')
    .sort((a, b) => orDefault_(sevRank[a.severity], 1) - orDefault_(sevRank[b.severity], 1) || String(a.createdAt).localeCompare(String(b.createdAt)));

  const reports = db_('reports')
    .where((r) => (!unitScope || r.unitId === unitScope) && r.submittedAt >= fromIso && r.submittedAt < toIso)
    .sort((a, b) => String(b.submittedAt).localeCompare(String(a.submittedAt)));

  return {
    period: { from: from, to: to },
    unitId: unitScope,
    generatedAt: now,
    totals: finishCounts_(totals),
    directives: finishCounts_(directives),
    byUnit: Object.values(byUnit).map(finishCounts_).sort((a, b) => orDefault_(b.complianceRate, -1) - orDefault_(a.complianceRate, -1)),
    byOfficer: Object.values(byOfficer).map(finishCounts_).sort((a, b) => b.late - a.late || b.pending - a.pending),
    byDay: Object.values(byDay).map(finishCounts_).sort((a, b) => a.date.localeCompare(b.date)),
    topMissedSites: Object.values(bySite).sort((a, b) => b.missed - a.missed || b.completedLate - a.completedLate).slice(0, 10),
    lateTasks: tasks.filter((t) => t.status === 'late').sort((a, b) => String(b.dueDate).localeCompare(String(a.dueDate))).slice(0, 50),
    dueSoon: dueSoon,
    issues: {
      open: issues.filter((i) => i.status === 'open').length,
      inProgress: issues.filter((i) => i.status === 'inProgress').length,
      resolved: issues.filter((i) => i.status === 'resolved').length,
      openList: openIssues.slice(0, 20),
    },
    inspections: reports.length,
    recentReports: reports.slice(0, 10),
  };
}
