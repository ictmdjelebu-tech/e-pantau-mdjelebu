// JSON helpers - values from the Google Sheets backend arrive as ISO date strings,
// and numbers/booleans may arrive as text, so parse defensively.

DateTime? parseDate(dynamic v) {
  if (v == null || v == '') return null;
  if (v is DateTime) return v.toLocal();
  return DateTime.tryParse(v.toString())?.toLocal();
}

DateTime parseDateOr(dynamic v, [DateTime? fallback]) => parseDate(v) ?? fallback ?? DateTime.now();

String? dateToJson(DateTime? d) => d?.toUtc().toIso8601String();

double? asDouble(dynamic v) {
  if (v == null || v == '') return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

int asInt(dynamic v, [int fallback = 0]) {
  if (v == null || v == '') return fallback;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? double.tryParse(v.toString())?.toInt() ?? fallback;
}

bool asBool(dynamic v, [bool fallback = false]) {
  if (v == null || v == '') return fallback;
  if (v is bool) return v;
  final s = v.toString().toLowerCase();
  return s == 'true' || s == '1';
}

String? asString(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

List<T> asList<T>(dynamic v, T Function(dynamic e) map) {
  if (v is List) return v.map(map).toList();
  return <T>[];
}

Map<String, dynamic> asMap(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return v.map((k, e) => MapEntry(k.toString(), e));
  return <String, dynamic>{};
}

/// "yyyy-MM-dd" in local time.
String ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
