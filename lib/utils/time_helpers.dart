// Time Formatting Helpers (Bahasa Melayu)
// Reusable utility functions for formatting time and duration displays

const _months = ['Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun', 'Jul', 'Ogo', 'Sep', 'Okt', 'Nov', 'Dis'];
const _monthsLong = [
  'Januari', 'Februari', 'Mac', 'April', 'Mei', 'Jun',
  'Julai', 'Ogos', 'September', 'Oktober', 'November', 'Disember',
];
const _days = ['Isnin', 'Selasa', 'Rabu', 'Khamis', 'Jumaat', 'Sabtu', 'Ahad'];

/// Formats a DateTime to a readable time string (e.g., "5.00 ptg")
String formatTime(DateTime? time) {
  if (time == null) return '--:--';
  final hour = time.hour;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = hour < 12 ? 'pg' : (hour < 19 ? 'ptg' : 'mlm');
  final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
  return '$displayHour.$minute $period';
}

/// Formats a DateTime to a readable date string (e.g., "15 Okt 2026")
String formatDate(DateTime? time) {
  if (time == null) return '--/--/----';
  return '${time.day} ${_months[time.month - 1]} ${time.year}';
}

/// "Khamis, 15 Okt 2026"
String formatDateWithDay(DateTime? time) {
  if (time == null) return '--/--/----';
  return '${_days[time.weekday - 1]}, ${formatDate(time)}';
}

/// "Oktober 2026"
String formatMonthYear(DateTime time) => '${_monthsLong[time.month - 1]} ${time.year}';

String weekdayName(DateTime time) => _days[time.weekday - 1];

/// Formats a Duration to a readable string (e.g., "2j 30m")
String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  return '${hours}j ${minutes}m';
}

/// Formats a Duration to a detailed string (e.g., "2 jam 30 minit")
String formatDurationDetailed(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  if (hours > 0 && minutes > 0) return '$hours jam $minutes minit';
  if (hours > 0) return '$hours jam';
  if (minutes > 0) return '$minutes minit';
  return '0 minit';
}

/// Formats a DateTime to a readable date and time string (e.g., "15 Okt 2026, 5.00 ptg")
String formatDateTime(DateTime? time) {
  if (time == null) return '--/--/---- --:--';
  return '${formatDate(time)}, ${formatTime(time)}';
}

/// Short relative deadline, e.g. "Tamat dalam 2 jam", "Lewat 1 hari".
String formatDeadline(DateTime? due) {
  if (due == null) return 'Tiada tarikh akhir';
  final diff = due.difference(DateTime.now());
  final past = diff.isNegative;
  final d = diff.abs();
  String amount;
  if (d.inDays >= 1) {
    amount = '${d.inDays} hari';
  } else if (d.inHours >= 1) {
    amount = '${d.inHours} jam';
  } else {
    amount = '${d.inMinutes < 1 ? 1 : d.inMinutes} minit';
  }
  return past ? 'Lewat $amount' : 'Tamat dalam $amount';
}

/// "Baru sahaja", "5 minit lalu", "3 jam lalu", "2 hari lalu"
String formatAgo(DateTime? time) {
  if (time == null) return '-';
  final d = DateTime.now().difference(time);
  if (d.inMinutes < 1) return 'Baru sahaja';
  if (d.inHours < 1) return '${d.inMinutes} minit lalu';
  if (d.inDays < 1) return '${d.inHours} jam lalu';
  if (d.inDays < 30) return '${d.inDays} hari lalu';
  return formatDate(time);
}
