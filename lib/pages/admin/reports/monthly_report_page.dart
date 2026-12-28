// Monthly Report Page - System-wide monthly report

import 'package:flutter/material.dart';
import '../../../services/report_service.dart';
import 'report_view.dart';

class MonthlyReportPage extends StatelessWidget {
  const MonthlyReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ReportView(
      title: 'Laporan Bulanan',
      period: ReportPeriod.monthly,
    );
  }
}
