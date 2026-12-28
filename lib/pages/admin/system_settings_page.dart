// System Settings Page - Admin system configuration (stored in the Tetapan tab)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/system_settings_model.dart';
import '../../services/api_client.dart';
import '../../services/system_settings_service.dart';
import '../../theme/clay_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';

class SystemSettingsPage extends ConsumerStatefulWidget {
  const SystemSettingsPage({super.key});

  @override
  ConsumerState<SystemSettingsPage> createState() => _SystemSettingsPageState();
}

class _SystemSettingsPageState extends ConsumerState<SystemSettingsPage> {
  final SystemSettingsService _settingsService = SystemSettingsService();
  SystemSettings? _settings;
  bool _isLoading = true;
  bool _sweeping = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await _settingsService.getSettings();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _updateField(String field, dynamic value) async {
    try {
      await _settingsService.updateField(field, value);
      await _loadSettings();
      if (mounted) showAppSnackBar(context, message: 'Tetapan dikemas kini.');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    }
  }

  Future<void> _runSweep() async {
    setState(() => _sweeping = true);
    try {
      final r = await _settingsService.runSweep();
      if (mounted) {
        showAppSnackBar(
          context,
          message: 'Semakan selesai: ${r['generated'] ?? 0} tugasan dijana, ${r['reminders'] ?? 0} peringatan, ${r['late'] ?? 0} ditanda LEWAT.',
          duration: const Duration(seconds: 5),
        );
      }
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    } finally {
      if (mounted) setState(() => _sweeping = false);
    }
  }

  Future<void> _editNumber(String field, String title, int current, {String suffix = '', int min = 0, int max = 10000}) async {
    final controller = TextEditingController(text: '$current');
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(suffixText: suffix),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(context, int.tryParse(controller.text.trim())), child: const Text('Simpan')),
        ],
      ),
    );
    if (value == null) return;
    if (value < min || value > max) {
      if (mounted) showAppSnackBar(context, message: 'Nilai mesti antara $min dan $max.', isError: true);
      return;
    }
    await _updateField(field, value);
  }

  Future<void> _editTime(String field, String current) async {
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.tryParse(parts[0]) ?? 17, minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0),
    );
    if (picked == null) return;
    await _updateField(field, '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Tetapan Sistem')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : s == null
              ? EmptyMessage(icon: Icons.error_outline, message: _error ?? 'Gagal memuatkan tetapan.', action: ElevatedButton(onPressed: _loadSettings, child: const Text('Cuba lagi')))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  children: [
                    PanelCard(
                      title: 'e-PANTAU: Pemantauan Tempoh Masa',
                      child: Column(
                        children: [
                          _tile('Masa tamat lalai', 'Tugasan berjadual mesti selesai sebelum ${s.defaultDueTime}', () => _editTime('defaultDueTime', s.defaultDueTime)),
                          _tile('Peringatan kepada pegawai', '${s.reminderHoursBefore} jam sebelum tarikh akhir',
                              () => _editNumber('reminderHoursBefore', 'Jam sebelum tarikh akhir', s.reminderHoursBefore, suffix: 'jam', min: 1, max: 48)),
                          _tile('Jana tugasan lebih awal', '${s.generateDaysAhead} hari ke hadapan',
                              () => _editNumber('generateDaysAhead', 'Bilangan hari', s.generateDaysAhead, suffix: 'hari', min: 1, max: 31)),
                          _tile('Radius lokasi lalai', '${s.defaultSiteRadiusMeters} meter',
                              () => _editNumber('defaultSiteRadiusMeters', 'Radius (meter)', s.defaultSiteRadiusMeters, suffix: 'm', min: 20, max: 5000)),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('E-mel notifikasi kelewatan'),
                            subtitle: const Text('Ringkasan tugasan lewat dihantar kepada YDP dan Ketua Jabatan.', style: ClayTypography.bodySmall),
                            value: s.emailNotifications,
                            onChanged: (v) => _updateField('emailNotifications', v),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Sistem menyemak tarikh akhir secara automatik setiap 15 minit. Gunakan butang di bawah untuk menyemak sekarang.',
                            style: ClayTypography.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _sweeping ? null : _runSweep,
                              icon: _sweeping ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.playlist_add_check),
                              label: const Text('Jalankan semakan tarikh akhir sekarang'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PanelCard(
                      title: 'Keselamatan',
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Benarkan lokasi palsu (mock GPS)'),
                            subtitle: Text('Tidak disyorkan. Untuk ujian sahaja.', style: ClayTypography.bodySmall.copyWith(color: StatusColors.red)),
                            value: s.allowMockLocations,
                            onChanged: (v) => _updateField('allowMockLocations', v),
                          ),
                          _tile('Tempoh suntingan rekod', '${s.editWindowHours} jam',
                              () => _editNumber('editWindowHours', 'Tempoh suntingan', s.editWindowHours, suffix: 'jam', min: 1, max: 72)),
                        ],
                      ),
                    ),
                    PanelCard(
                      title: 'Kehadiran',
                      child: Column(
                        children: [
                          _tile('Waktu mula kerja', s.workStartTime, () => _editTime('workStartTime', s.workStartTime)),
                          _tile('Tempoh tenggang lewat', '${s.gracePeriodMinutes} minit',
                              () => _editNumber('gracePeriodMinutes', 'Tempoh tenggang', s.gracePeriodMinutes, suffix: 'minit', max: 120)),
                          _tile('Radius daftar masuk', '${s.checkinRadiusMeters} meter',
                              () => _editNumber('checkinRadiusMeters', 'Radius (meter)', s.checkinRadiusMeters, suffix: 'm', min: 50, max: 5000)),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _tile(String title, String subtitle, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: ClayTypography.cardTitle),
      subtitle: Text(subtitle, style: ClayTypography.bodySmall),
      trailing: const Icon(Icons.edit_outlined, size: 18, color: ClayColors.textSecondary),
      onTap: onTap,
    );
  }
}
