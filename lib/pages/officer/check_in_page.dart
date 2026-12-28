// Check In Page - Officer check-in/check-out with GPS

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/clay_theme.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';
import '../../services/geo_location_service.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/clay_button.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_header_banner.dart';
import 'my_history_page.dart';
import '../../widgets/common_widgets.dart';

class CheckInPage extends ConsumerStatefulWidget {
  final String? taskId;

  const CheckInPage({super.key, this.taskId});

  @override
  ConsumerState<CheckInPage> createState() => _CheckInPageState();
}

class _CheckInPageState extends ConsumerState<CheckInPage> {
  final _geoService = GeoLocationService();
  bool _isLoading = false;
  LocationData? _currentLocation;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    // Refresh attendance state to ensure isCheckedIn is up-to-date
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(attendanceProvider.notifier).refresh();
    });
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoading = true);
    try {
      final hasPermission = await _geoService.ensurePermissions();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Kebenaran lokasi diperlukan'),
              backgroundColor: ClayColors.clayRed,
            ),
          );
        }
        return;
      }

      final location = await _geoService.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentLocation = location;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ralat: $e')),
        );
      }
    }
  }

  Future<void> _checkIn() async {
    if (_currentLocation == null) return;
    if (_currentLocation!.isMocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi palsu dikesan. Tidak boleh daftar masuk.'),
          backgroundColor: ClayColors.clayRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    await ref.read(attendanceProvider.notifier).checkIn(
          latitude: _currentLocation!.latitude,
          longitude: _currentLocation!.longitude,
          address: _currentLocation!.address,
          isMocked: _currentLocation!.isMocked,
        );

    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daftar masuk berjaya!'),
          backgroundColor: ClayColors.secondaryAccent,
        ),
      );
    }
  }

  Future<void> _checkOut() async {
    if (_currentLocation == null) return;
    if (_currentLocation!.isMocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi palsu dikesan. Tidak boleh daftar keluar.'),
          backgroundColor: ClayColors.clayRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    await ref.read(attendanceProvider.notifier).checkOut(
          latitude: _currentLocation!.latitude,
          longitude: _currentLocation!.longitude,
          address: _currentLocation!.address,
          isMocked: _currentLocation!.isMocked,
        );

    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daftar keluar berjaya!'),
          backgroundColor: ClayColors.secondaryAccent,
        ),
      );
    }
  }

  Future<void> _updateLocation() async {
    if (_currentLocation == null) return;
    if (_currentLocation!.isMocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi palsu dikesan. Tidak boleh kemas kini lokasi.'),
          backgroundColor: ClayColors.clayRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    await ref.read(attendanceProvider.notifier).updateLocation(
          latitude: _currentLocation!.latitude,
          longitude: _currentLocation!.longitude,
          address: _currentLocation!.address,
          isMocked: _currentLocation!.isMocked,
        );

    // If opened from a task card, mark the task as completed
    final taskId = widget.taskId;
    if (taskId != null && taskId.isNotEmpty) {
      try {
        await ref.read(taskProvider.notifier).updateTaskStatus(
          taskId,
          TaskStatus.completed,
          notes: 'Lokasi dikongsi melalui tugasan.',
        );
      } catch (e) {
        // silently ignore task update errors
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi berjaya dikemas kini!'),
          backgroundColor: ClayColors.secondaryAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final attendanceState = ref.watch(attendanceProvider);
    final isCheckedIn = attendanceState.isCheckedIn;
    final todayRecord = attendanceState.todayRecord;

    return BackgroundImage(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Kehadiran'),
        actions: [
          ClayHeaderAction(
            icon: Icons.refresh,
            semanticLabel: 'Muat semula',
            onPressed: _getCurrentLocation,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Status card
              _buildStatusCard(context, isCheckedIn, todayRecord),
              const SizedBox(height: 24),

              // Location info
              if (_currentLocation != null) ...[
                _buildLocationCard(context, _currentLocation!),
                const SizedBox(height: 24),
              ],

              // Action buttons
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (isCheckedIn)
                Row(
                  children: [
                    Expanded(
                      child: ClayButton(
                        text: 'Daftar Keluar',
                        icon: Icons.logout,
                        color: ClayColors.primaryAccent,
                        onPressed: _currentLocation == null ? null : _checkOut,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ClayButton(
                        text: 'Kemas Kini Lokasi',
                        icon: Icons.location_on,
                        color: ClayColors.primaryAccent,
                        onPressed: _currentLocation == null ? null : _updateLocation,
                      ),
                    ),
                  ],
                )
              else
                ClayButton(
                  text: 'Daftar Masuk',
                  icon: Icons.login,
                  color: ClayColors.secondaryAccent,
                  onPressed: _currentLocation == null ? null : _checkIn,
                ),

              const SizedBox(height: 16),

              // History button
              ClayButton(
                text: 'Lihat Sejarah',
                icon: Icons.history,
                color: ClayColors.iconBackground,
                textColor: ClayColors.textPrimary,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const MyHistoryPage()),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildStatusCard(BuildContext context, bool isCheckedIn, dynamic todayRecord) {
    // Green = on duty, amber = action needed. Text colours are AA on their tints.
    final statusColor = isCheckedIn ? const Color(0xFF15803D) : const Color(0xFF92400E);
    final statusBg = isCheckedIn ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);
    final statusText = isCheckedIn ? 'Sedang bertugas' : 'Belum daftar masuk';
    final icon = isCheckedIn ? Icons.verified_user_outlined : Icons.access_time;

    return ClayCard(
      color: statusBg,
      border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: statusColor, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  statusText,
                  style: ClayTypography.sectionTitle.copyWith(color: statusColor),
                ),
              ),
            ],
          ),
          if (todayRecord?.checkIn != null) ...[
            const SizedBox(height: 12),
            Text(
              'Daftar masuk: ${formatTime(todayRecord.checkIn!.time)}',
              style: ClayTypography.body.copyWith(color: ClayColors.textPrimary),
            ),
            if (todayRecord?.duration != null) ...[
              const SizedBox(height: 4),
              Text(
                'Tempoh: ${formatDuration(todayRecord.duration!)}',
                style: ClayTypography.bodySmall.copyWith(color: ClayColors.textPrimary),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildLocationCard(BuildContext context, LocationData location) {
    final bool outsideMalaysia =
        location.latitude < 1.0 ||
        location.latitude > 7.5 ||
        location.longitude < 99.0 ||
        location.longitude > 120.0;

    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.location_on, color: ClayColors.primaryAccent),
              SizedBox(width: 8),
              Text('Lokasi Semasa', style: ClayTypography.cardTitle),
            ],
          ),
          const SizedBox(height: 12),
          Text(location.address, style: ClayTypography.body),
          const SizedBox(height: 8),
          Text(
            'Lat: ${location.latitude.toStringAsFixed(5)}, Lng: ${location.longitude.toStringAsFixed(5)}',
            style: ClayTypography.bodySmall.copyWith(color: ClayColors.textSecondary),
          ),
          if (location.accuracy != null)
            Text(
              'Ketepatan: ${location.accuracy!.toStringAsFixed(1)}m',
              style: ClayTypography.bodySmall.copyWith(color: ClayColors.textMuted),
            ),
          if (outsideMalaysia) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: ClayColors.primaryAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(ClayRadius.chip),
                border: Border.all(color: ClayColors.primaryAccent.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: ClayColors.primaryAccent, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Lokasi kelihatan salah (di luar Malaysia). Tekan Kesan Semula Lokasi.',
                      style: ClayTypography.metadata.copyWith(
                        color: ClayColors.primaryAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (location.isMocked) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: ClayColors.primaryAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(ClayRadius.chip),
                border: Border.all(color: ClayColors.primaryAccent.withValues(alpha: 0.3)),
              ),
              child: Text(
                'LOKASI PALSU DIKESAN',
                style: ClayTypography.metadata.copyWith(
                  color: ClayColors.primaryAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          ClayButton(
            text: 'Kesan Semula Lokasi',
            icon: Icons.refresh,
            color: ClayColors.iconBackground,
            textColor: ClayColors.textPrimary,
            onPressed: _getCurrentLocation,
          ),
        ],
      ),
    );
  }
}
