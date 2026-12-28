// Monitoring Providers - sites, schedules, issues and the YDP dashboard

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/monitoring_service.dart';
import '../services/photo_service.dart';
import 'auth_provider.dart';

final monitoringServiceProvider = Provider<MonitoringService>((ref) => MonitoringService());

final photoServiceProvider = Provider<PhotoService>((ref) => PhotoService());

// Sites visible to the user (heads of department: their own department)
final sitesProvider = FutureProvider.autoDispose<List<SiteModel>>((ref) async {
  ref.watch(currentUserProvider);
  return ref.watch(monitoringServiceProvider).getSites();
});

final schedulesProvider = FutureProvider.autoDispose<List<ScheduleModel>>((ref) async {
  ref.watch(currentUserProvider);
  return ref.watch(monitoringServiceProvider).getSchedules();
});

// Issues list, filtered by status ("null" = all)
final issuesProvider = FutureProvider.autoDispose.family<List<IssueModel>, IssueStatus?>((ref, status) async {
  ref.watch(currentUserProvider);
  return ref.watch(monitoringServiceProvider).getIssues(statuses: status == null ? null : [status]);
});

// ---------------------------------------------------------------------------
// Dashboard filter (period + department)
// ---------------------------------------------------------------------------

enum DashboardPeriod { today, week, month, lastMonth }

const dashboardPeriodLabels = <DashboardPeriod, String>{
  DashboardPeriod.today: 'Hari ini',
  DashboardPeriod.week: '7 hari',
  DashboardPeriod.month: 'Bulan ini',
  DashboardPeriod.lastMonth: 'Bulan lepas',
};

class DashboardFilter {
  final DashboardPeriod period;
  final String? unitId;

  const DashboardFilter({this.period = DashboardPeriod.month, this.unitId});

  (DateTime, DateTime) get range {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (period) {
      case DashboardPeriod.today:
        return (today, today);
      case DashboardPeriod.week:
        return (today.subtract(const Duration(days: 6)), today);
      case DashboardPeriod.month:
        return (DateTime(now.year, now.month, 1), today);
      case DashboardPeriod.lastMonth:
        return (DateTime(now.year, now.month - 1, 1), DateTime(now.year, now.month, 0));
    }
  }

  DashboardFilter copyWith({DashboardPeriod? period, String? unitId, bool clearUnit = false}) =>
      DashboardFilter(period: period ?? this.period, unitId: clearUnit ? null : unitId ?? this.unitId);

  @override
  bool operator ==(Object other) => other is DashboardFilter && other.period == period && other.unitId == unitId;

  @override
  int get hashCode => Object.hash(period, unitId);
}

final dashboardFilterProvider = StateProvider<DashboardFilter>((ref) => const DashboardFilter());

final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardSummary>((ref) async {
  final user = ref.watch(currentUserProvider);
  final filter = ref.watch(dashboardFilterProvider);
  final (from, to) = filter.range;
  return ref.watch(monitoringServiceProvider).getDashboard(
        from: from,
        to: to,
        unitId: (user?.isHeadOfUnit ?? false) ? user!.unitId : filter.unitId,
      );
});
