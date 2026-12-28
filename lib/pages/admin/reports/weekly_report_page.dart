// Weekly Report Page - System-wide weekly report

import 'package:flutter/material.dart';
import '../../../services/report_service.dart';
import 'report_view.dart';

class WeeklyReportPage extends StatelessWidget {
  const WeeklyReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ReportView(
      title: 'Laporan Mingguan',
      period: ReportPeriod.weekly,
    );
  }
}
