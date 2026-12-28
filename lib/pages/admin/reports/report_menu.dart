// Report Menu - shared "choose a report period" screen for system and department reports.

import 'package:flutter/material.dart';
import '../../../services/report_service.dart';
import '../../../theme/clay_theme.dart';
import '../../../widgets/clay_list_card.dart';
import 'report_view.dart';

class ReportMenu extends StatelessWidget {
  final String title;
  final String intro;

  /// Null = all departments (system report).
  final String? unitId;

  /// Appended to each report title, e.g. "Jabatan".
  final String titleSuffix;

  const ReportMenu({
    super.key,
    required this.title,
    required this.intro,
    this.unitId,
    this.titleSuffix = '',
  });

  void _open(BuildContext context, String name, ReportPeriod period) {
    final full = titleSuffix.isEmpty ? name : '$name $titleSuffix';
    Navigator.push(context, MaterialPageRoute(builder: (_) => ReportView(title: full, period: period, unitId: unitId)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(ClaySpacing.pagePadding),
        children: [
          Text(intro, style: ClayTypography.body),
          const SizedBox(height: ClaySpacing.md),
          ClayListCard(
            icon: Icons.today_outlined,
            title: 'Laporan Harian',
            subtitle: 'Kehadiran dan rekod bagi satu hari',
            onTap: () => _open(context, 'Laporan Harian', ReportPeriod.daily),
          ),
          const SizedBox(height: 10),
          ClayListCard(
            icon: Icons.calendar_view_week_outlined,
            title: 'Laporan Mingguan',
            subtitle: 'Ringkasan 7 hari, boleh dieksport ke PDF',
            onTap: () => _open(context, 'Laporan Mingguan', ReportPeriod.weekly),
          ),
          const SizedBox(height: 10),
          ClayListCard(
            icon: Icons.calendar_month_outlined,
            title: 'Laporan Bulanan',
            subtitle: 'Ringkasan sebulan, boleh dieksport ke PDF',
            onTap: () => _open(context, 'Laporan Bulanan', ReportPeriod.monthly),
          ),
        ],
      ),
    );
  }
}
