// Unit Attendance Page - View all officers' attendance

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/clay_theme.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/attendance_service.dart';
import '../../utils/time_helpers.dart';
import '../../utils/error_helper.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_header_banner.dart';
import '../../widgets/clay_search_bar.dart';
import '../../widgets/epantau_widgets.dart';

class UnitAttendancePage extends ConsumerStatefulWidget {
  const UnitAttendancePage({super.key});

  @override
  ConsumerState<UnitAttendancePage> createState() => _UnitAttendancePageState();
}

class _UnitAttendancePageState extends ConsumerState<UnitAttendancePage> {
  final AttendanceService _attendanceService = AttendanceService();
  List<AttendanceModel> _records = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final unitId = ref.read(currentUserProvider)?.unitId;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    if (unitId == null) {
      setState(() {
        _isLoading = false;
        _error = 'Akaun anda belum ditetapkan kepada jabatan.';
      });
      return;
    }

    try {
      final records = await _attendanceService.getUnitAttendance(unitId);
      final today = DateTime.now();
      final todayRecords = records.where((record) {
        final recordDate = DateTime.parse(record.date);
        return recordDate.year == today.year &&
               recordDate.month == today.month &&
               recordDate.day == today.day;
      }).toList();
      if (!mounted) return;
      setState(() {
        _records = todayRecords;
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

  List<AttendanceModel> get _filteredRecords {
    if (_searchQuery.isEmpty) return _records;
    final query = _searchQuery.toLowerCase();
    return _records.where((record) =>
      record.userName.toLowerCase().contains(query)
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Kehadiran Jabatan'),
        actions: [
          ClayHeaderAction(
            icon: Icons.refresh,
            semanticLabel: 'Muat semula',
            onPressed: _load,
          ),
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

    final filtered = _filteredRecords;
    final working = _records.where((r) => r.isCurrentlyWorking).length;

    return Column(
      children: [
        ClaySearchBar(
          hintText: 'Cari nama pegawai',
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          onChanged: (value) => setState(() => _searchQuery = value),
        ),
        if (_records.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Row(
              children: [
                Text('${_records.length} rekod', style: ClayTypography.metadata),
                const Spacer(),
                Text('$working sedang bertugas', style: ClayTypography.metadata.copyWith(color: StatusColors.green)),
              ],
            ),
          ),
        Expanded(
          child: filtered.isEmpty
              ? EmptyMessage(
                  icon: _records.isEmpty ? Icons.event_busy : Icons.search_off,
                  message: _records.isEmpty
                      ? 'Belum ada rekod kehadiran.\nRekod akan dipaparkan selepas pegawai daftar masuk.'
                      : 'Tiada pegawai sepadan. Cuba carian lain.',
                  action: _records.isEmpty
                      ? OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Muat semula'))
                      : null,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _recordCard(filtered[index]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _recordCard(AttendanceModel record) {
    final working = record.isCurrentlyWorking;
    final times = <String>[
      if (record.checkIn != null) 'Masuk ${formatTime(record.checkIn!.time)}',
      if (record.checkOut != null) 'Keluar ${formatTime(record.checkOut!.time)}',
      if (record.totalHours != null) '${record.totalHours!.toStringAsFixed(1)} jam',
    ];
    return ClayCard(
      margin: const EdgeInsets.only(bottom: 10),
      leftAccentBorder: BorderSide(color: working ? StatusColors.green : StatusColors.grey, width: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(record.userName, style: ClayTypography.cardTitle)),
              const SizedBox(width: 8),
              StatusPill(
                label: working ? 'Bertugas' : (record.isCheckedOut ? 'Telah keluar' : 'Belum masuk'),
                color: working ? StatusColors.green : StatusColors.grey,
                background: working ? StatusColors.greenBg : StatusColors.greyBg,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(record.date, style: ClayTypography.bodySmall),
          if (times.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(times.join('  ·  '), style: ClayTypography.body.copyWith(color: ClayColors.textPrimary)),
          ],
          if (record.checkIn?.address.isNotEmpty ?? false) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 16, color: ClayColors.textMuted),
                const SizedBox(width: 4),
                Expanded(child: Text(record.checkIn!.address, style: ClayTypography.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
