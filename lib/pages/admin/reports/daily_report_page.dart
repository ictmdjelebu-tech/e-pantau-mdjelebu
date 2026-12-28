// Daily Report Page - System-wide daily report

import 'package:flutter/material.dart';
import '../../../services/report_service.dart';
import 'report_view.dart';

class DailyReportPage extends StatelessWidget {
  const DailyReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ReportView(
      title: 'Laporan Harian',
      period: ReportPeriod.daily,
    );
  }
}
