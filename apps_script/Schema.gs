// e-PANTAU MDJ - Database schema
//
// Each table is one tab in the Google Sheet. Row 1 holds the column keys,
// in the order listed here. Column types:
//   s = string, n = number, b = boolean, j = JSON (object/array), d = ISO date-time string
//
// All cells are stored as plain text so Sheets never auto-converts values.
// Adding a column: append it to the end of the list and run setup() again.

const ROLES = {
  ADMIN: 'admin',
  YDP: 'ydp',
  HOU: 'head_of_unit',
  OFFICER: 'officer',
};

const MANAGERS = [ROLES.ADMIN, ROLES.YDP, ROLES.HOU];

const SCHEMA = {
  users: {
    sheet: 'Pengguna',
    cols: {
      id: 's', email: 's', name: 's', phoneNumber: 's', role: 's', unitId: 's',
      employeeId: 's', designation: 's', photoUrl: 's', isActive: 'b',
      lastLocation: 'j', passwordHash: 's', salt: 's', mustChangePassword: 'b',
      createdAt: 'd', updatedAt: 'd',
    },
  },
  sessions: {
    sheet: 'Sesi',
    cols: { id: 's', userId: 's', createdAt: 'd', expiresAt: 'd' },
  },
  units: {
    sheet: 'Jabatan',
    cols: {
      id: 's', name: 's', code: 's', description: 's', headOfUnitId: 's',
      location: 'j', isActive: 'b', createdAt: 'd', updatedAt: 'd',
    },
  },
  sites: {
    sheet: 'Lokasi',
    cols: {
      id: 's', name: 's', category: 's', address: 's', latitude: 'n', longitude: 'n',
      radiusMeters: 'n', unitId: 's', notes: 's', isActive: 'b',
      createdAt: 'd', updatedAt: 'd',
    },
  },
  schedules: {
    sheet: 'Jadual',
    cols: {
      id: 's', title: 's', category: 's', description: 's', siteId: 's', siteName: 's',
      unitId: 's', assignedTo: 's', assignedToName: 's', frequency: 's',
      daysOfWeek: 'j', dayOfMonth: 'n', dueTime: 's', startDate: 's', endDate: 's',
      requirePhoto: 'b', minPhotos: 'n', requireGps: 'b', priority: 's', isActive: 'b',
      createdBy: 's', createdByName: 's', createdAt: 'd', updatedAt: 'd',
    },
  },
  tasks: {
    sheet: 'Tugasan',
    cols: {
      id: 's', source: 's', scheduleId: 's', title: 's', category: 's', description: 's',
      siteId: 's', siteName: 's', locationDescription: 's', unitId: 's',
      assignedTo: 's', assignedToName: 's', assignedBy: 's', assignedByName: 's',
      assignedByRole: 's', priority: 's', taskType: 's', status: 's',
      scheduledDate: 's', startAt: 'd', dueDate: 'd', completedAt: 'd',
      completedLate: 'b', completionNotes: 's', reportId: 's',
      requirePhoto: 'b', minPhotos: 'n', requireGps: 'b',
      reminderSentAt: 'd', lateNotifiedAt: 'd', progressUpdates: 'j', attachments: 'j',
      createdAt: 'd', updatedAt: 'd',
    },
  },
  reports: {
    sheet: 'Laporan',
    cols: {
      id: 's', taskId: 's', scheduleId: 's', siteId: 's', siteName: 's', unitId: 's',
      officerId: 's', officerName: 's', startedAt: 'd', submittedAt: 'd',
      latitude: 'n', longitude: 'n', accuracy: 'n', isMocked: 'b', address: 's',
      distanceMeters: 'n', withinRadius: 'b', condition: 's', notes: 's',
      photos: 'j', issueCount: 'n', submittedLate: 'b', createdAt: 'd',
    },
  },
  issues: {
    sheet: 'Isu',
    cols: {
      id: 's', title: 's', description: 's', severity: 's', status: 's',
      taskId: 's', reportId: 's', siteId: 's', siteName: 's', unitId: 's',
      reportedBy: 's', reportedByName: 's', assignedTo: 's', assignedToName: 's',
      photoUrl: 's', actions: 'j', resolvedAt: 'd', resolvedBy: 's',
      createdAt: 'd', updatedAt: 'd',
    },
  },
  changes: {
    sheet: 'LogPerubahan',
    cols: {
      id: 's', entity: 's', entityId: 's', action: 's', fromValue: 's', toValue: 's',
      reason: 's', byUserId: 's', byName: 's', createdAt: 'd',
    },
  },
  notifications: {
    sheet: 'Notifikasi',
    cols: {
      id: 's', userId: 's', title: 's', body: 's', type: 's', relatedId: 's',
      isRead: 'b', readAt: 'd', sentVia: 's', sentAt: 'd', isPrivate: 'b', createdAt: 'd',
    },
  },
  attendance: {
    sheet: 'Kehadiran',
    cols: {
      id: 's', userId: 's', userName: 's', unitId: 's', date: 's', checkIn: 'j',
      checkOut: 'j', status: 's', notes: 's', totalHours: 'n', isLate: 'b',
      createdAt: 'd', updatedAt: 'd',
    },
  },
  locationLogs: {
    sheet: 'LogLokasi',
    cols: {
      id: 's', userId: 's', userName: 's', unitId: 's', timestamp: 'd',
      latitude: 'n', longitude: 'n', address: 's', status: 's', customStatus: 's',
      activityTitle: 's', activityDescription: 's', photoUrl: 's', isMocked: 'b',
      isEdited: 'b', editHistory: 'j', sharedWith: 'j', createdAt: 'd',
    },
  },
  settings: {
    sheet: 'Tetapan',
    cols: { id: 's', value: 'j', updatedAt: 'd' },
  },
};

// Defaults for the Tetapan tab. Any key missing from the sheet falls back to these.
const DEFAULT_SETTINGS = {
  allowMockLocations: false,
  editWindowHours: 15,
  checkinRadiusMeters: 500,
  autoClockOut: false,
  checkinReminders: true,
  checkoutReminders: true,
  locationUpdateReminders: false,
  workStartTime: '08:00',
  gracePeriodMinutes: 10,
  // e-PANTAU
  defaultDueTime: '17:00',
  reminderHoursBefore: 2,
  generateDaysAhead: 7,
  defaultSiteRadiusMeters: 200,
  emailNotifications: true,
  sessionDays: 60,
};
