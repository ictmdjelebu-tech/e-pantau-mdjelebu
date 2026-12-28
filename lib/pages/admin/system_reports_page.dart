// System Reports Page - Admin system-wide reports

import 'package:flutter/material.dart';
import 'reports/report_menu.dart';

class SystemReportsPage extends StatelessWidget {
  const SystemReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ReportMenu(
      title: 'Laporan Sistem',
      intro: 'Jana laporan kehadiran bagi semua jabatan Majlis Daerah Jelebu.',
    );
  }
}
