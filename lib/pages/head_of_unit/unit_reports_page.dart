// Unit Reports Page - Generate and view the head of department's own unit reports

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';
import '../admin/reports/report_menu.dart';

class UnitReportsPage extends ConsumerWidget {
  const UnitReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ReportMenu(
      title: 'Laporan Jabatan',
      intro: 'Jana laporan kehadiran bagi pegawai di jabatan anda.',
      unitId: ref.watch(currentUserProvider)?.unitId,
      titleSuffix: 'Jabatan',
    );
  }
}
