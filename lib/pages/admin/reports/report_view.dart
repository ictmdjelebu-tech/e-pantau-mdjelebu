// Report View - Shared report renderer with PDF export

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../theme/clay_theme.dart';
import '../../../widgets/epantau_widgets.dart' show EmptyMessage, StatusColors;
import '../../../providers/providers.dart';
import '../../../services/report_service.dart';
import '../../../utils/time_helpers.dart';
import '../../../utils/error_helper.dart';
import '../../../widgets/clay_card.dart';
import '../../../widgets/clay_header_banner.dart';
import '../../../widgets/clay_metric_card.dart';

class ReportView extends ConsumerStatefulWidget {
  final String title;
  final ReportPeriod period;
  final String? unitId;

  const ReportView({
    super.key,
    required this.title,
    required this.period,
    this.unitId,
  });

  @override
  ConsumerState<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends ConsumerState<ReportView> {
  final ReportService _reportService = ReportService();
  ReportData? _data;
  bool _isLoading = true;
  String? _error;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _initializeDefaultDates();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _initializeDefaultDates() {
    final now = DateTime.now();
    switch (widget.period) {
      case ReportPeriod.daily:
        _startDate = DateTime(now.year, now.month, now.day);
        _endDate = _startDate!.add(const Duration(days: 1)).subtract(const Duration(seconds: 1));
        break;
      case ReportPeriod.weekly:
        _startDate = now.subtract(const Duration(days: 7));
        _endDate = now;
        break;
      case ReportPeriod.monthly:
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month + 1, 1).subtract(const Duration(seconds: 1));
        break;
    }
  }

  Future<void> _load() async {
    final user = ref.read(currentUserProvider);
    setState(() {
      _isLoading = true;
      _error = null;
    });

    if (user == null) {
      setState(() {
        _isLoading = false;
        _error = 'Belum log masuk.';
      });
      return;
    }

    try {
      final data = await _reportService.generate(
        user: user,
        period: widget.period,
        unitId: widget.unitId,
        startDate: _startDate,
        endDate: _endDate,
      );
      if (!mounted) return;
      setState(() {
        _data = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorHelper.formatErrorMessage(e.toString());
        _isLoading = false;
      });
    }
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      initialDateRange: DateTimeRange(start: _startDate!, end: _endDate!),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _load();
    }
  }

  Future<void> _exportPdf() async {
    final data = _data;
    if (data == null) return;
    try {
      final bytes = await _buildPdf(data);
      await Printing.sharePdf(
        bytes: bytes,
        filename:
            '${data.periodLabel.toLowerCase()}_report_${data.endDate.toIso8601String().split('T')[0]}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Eksport gagal: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          ClayHeaderAction(
            icon: Icons.calendar_today,
            semanticLabel: 'Pilih julat tarikh',
            onPressed: _selectDateRange,
          ),
          ClayHeaderAction(
            icon: Icons.refresh,
            semanticLabel: 'Muat semula',
            onPressed: _load,
          ),
          ClayHeaderAction(
            icon: Icons.picture_as_pdf,
            semanticLabel: 'Eksport PDF',
            onPressed: _data == null ? null : _exportPdf,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyMessage(
        icon: Icons.error_outline,
        message: _error!,
        action: FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Cuba lagi')),
      );
    }

    final data = _data!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            '${formatDate(data.startDate)} - ${formatDate(data.endDate)}',
            style: ClayTypography.body.copyWith(color: ClayColors.textSecondary),
          ),
          const SizedBox(height: 20),
          _sectionTitle('Kehadiran'),
          _statGrid([
            _Stat('Rekod', '${data.totalRecords}', Icons.event_note, ClayColors.primaryAccent),
            _Stat('Daftar masuk', '${data.checkIns}', Icons.login, ClayColors.secondaryAccent),
            _Stat('Daftar keluar', '${data.checkOuts}', Icons.logout, ClayColors.secondaryAccent),
            _Stat('Jumlah jam', data.totalHours.toStringAsFixed(1), Icons.timer, ClayColors.primaryAccent),
            _Stat('Lewat', '${data.lateCount}', Icons.warning_amber, StatusColors.red),
            _Stat('Pegawai', '${data.uniqueOfficers}', Icons.people, ClayColors.secondaryAccent),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('Tugasan'),
          _statGrid([
            _Stat('Diberi', '${data.tasksAssigned}', Icons.assignment, ClayColors.primaryAccent),
            _Stat('Selesai', '${data.tasksCompleted}', Icons.check_circle, StatusColors.green),
            _Stat('Sedang dilaksana', '${data.tasksInProgress}', Icons.pending, ClayColors.secondaryAccent),
            _Stat('Belum selesai', '${data.tasksPending}', Icons.hourglass_empty, StatusColors.yellow),
            _Stat('Lewat', '${data.tasksOverdue}', Icons.warning_amber, StatusColors.red),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('Kehadiran Mengikut Pegawai'),
          if (data.officerRows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('Tiada rekod kehadiran dalam tempoh ini.', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary)),
            )
          else
            ClayCard(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text('Pegawai', style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 2, child: Text('Daftar masuk', textAlign: TextAlign.center, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 2, child: Text('Daftar keluar', textAlign: TextAlign.center, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 1, child: Text('Lewat', textAlign: TextAlign.center, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 2, child: Text('Jam', textAlign: TextAlign.right, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  // Rows
                  ...data.officerRows.map((r) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text(r.name, style: ClayTypography.body)),
                        Expanded(flex: 2, child: Text('${r.checkIns}', textAlign: TextAlign.center)),
                        Expanded(flex: 2, child: Text('${r.checkOuts}', textAlign: TextAlign.center)),
                        Expanded(flex: 1, child: Text('${r.lateCount}', textAlign: TextAlign.center, style: TextStyle(color: r.lateCount > 0 ? StatusColors.red : null, fontWeight: r.lateCount > 0 ? FontWeight.w700 : null))),
                        Expanded(flex: 2, child: Text('${r.totalHours.toStringAsFixed(1)}h', textAlign: TextAlign.right)),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          const SizedBox(height: 20),
          _sectionTitle('Kehadiran Mengikut Jabatan'),
          if (data.unitRows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('Tiada rekod kehadiran jabatan dalam tempoh ini.', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary)),
            )
          else
            ClayCard(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text('Jabatan', style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 2, child: Text('Rekod', textAlign: TextAlign.center, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 2, child: Text('Daftar masuk', textAlign: TextAlign.center, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 2, child: Text('Daftar keluar', textAlign: TextAlign.center, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 1, child: Text('Lewat', textAlign: TextAlign.center, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                        Expanded(flex: 2, child: Text('Jam', textAlign: TextAlign.right, style: ClayTypography.body.copyWith(fontWeight: FontWeight.bold, color: ClayColors.textSecondary))),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  // Rows
                  ...data.unitRows.map((r) {
                    final units = ref.read(unitProvider).units;
                    final unitName = units.where((u) => u.id == r.unitId).firstOrNull?.name ?? r.unitId;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(flex: 3, child: Text(unitName, style: ClayTypography.body)),
                          Expanded(flex: 2, child: Text('${r.officerCount}', textAlign: TextAlign.center)),
                          Expanded(flex: 2, child: Text('${r.checkIns}', textAlign: TextAlign.center)),
                          Expanded(flex: 2, child: Text('${r.checkOuts}', textAlign: TextAlign.center)),
                          Expanded(flex: 1, child: Text('${r.lateCount}', textAlign: TextAlign.center, style: TextStyle(color: r.lateCount > 0 ? StatusColors.red : null, fontWeight: r.lateCount > 0 ? FontWeight.w700 : null))),
                          Expanded(flex: 2, child: Text('${r.totalHours.toStringAsFixed(1)}h', textAlign: TextAlign.right)),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: ClayTypography.sectionTitle),
    );
  }

  Widget _statGrid(List<_Stat> stats) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: stats
          .map(
            (s) => SizedBox(
              width: 100,
              child: ClayMetricCard(
                value: s.value,
                label: s.label,
                icon: s.icon,
                accentColor: s.color,
              ),
            ),
          )
          .toList(),
    );
  }

  Future<Uint8List> _buildPdf(ReportData data) async {
    final doc = pw.Document();

    pw.Widget statRow(String label, String value) {
      return pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label),
          pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text('${widget.title} (${data.periodLabel})',
                style: pw.TextStyle(
                    fontSize: 20, fontWeight: pw.FontWeight.bold)),
          ),
          pw.Text(
              'Tempoh: ${formatDate(data.startDate)} - ${formatDate(data.endDate)}'),
          pw.SizedBox(height: 16),
          pw.Text('Kehadiran',
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          statRow('Jumlah rekod', '${data.totalRecords}'),
          statRow('Daftar masuk', '${data.checkIns}'),
          statRow('Daftar keluar', '${data.checkOuts}'),
          statRow('Jumlah jam', data.totalHours.toStringAsFixed(1)),
          statRow('Lewat', '${data.lateCount}'),
          statRow('Pegawai', '${data.uniqueOfficers}'),
          pw.SizedBox(height: 16),
          pw.Text('Tugasan',
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          statRow('Diberi', '${data.tasksAssigned}'),
          statRow('Selesai', '${data.tasksCompleted}'),
          statRow('Sedang dilaksana', '${data.tasksInProgress}'),
          statRow('Belum selesai', '${data.tasksPending}'),
          statRow('Lewat', '${data.tasksOverdue}'),
          pw.SizedBox(height: 16),
          pw.Text('Kehadiran Mengikut Pegawai',
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          if (data.officerRows.isEmpty)
            pw.Text('Tiada rekod kehadiran dalam tempoh ini.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Pegawai', 'Daftar masuk', 'Daftar keluar', 'Lewat', 'Jam'],
              data: data.officerRows
                  .map((r) => [
                        r.name,
                        '${r.checkIns}',
                        '${r.checkOuts}',
                        '${r.lateCount}',
                        r.totalHours.toStringAsFixed(1),
                      ])
                  .toList(),
            ),
          pw.SizedBox(height: 16),
          pw.Text('Kehadiran Mengikut Jabatan',
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          if (data.unitRows.isEmpty)
            pw.Text('Tiada rekod kehadiran jabatan dalam tempoh ini.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Jabatan', 'Rekod', 'Daftar masuk', 'Daftar keluar', 'Lewat', 'Jam'],
              data: data.unitRows
                  .map((r) => [
                        r.unitId,
                        '${r.officerCount}',
                        '${r.checkIns}',
                        '${r.checkOuts}',
                        '${r.lateCount}',
                        r.totalHours.toStringAsFixed(1),
                      ])
                  .toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }
}

class _Stat {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  _Stat(this.label, this.value, this.icon, this.color);
}
