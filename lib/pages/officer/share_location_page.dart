// Share Location Page - Share current location and activity

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/clay_theme.dart';
import '../../providers/providers.dart';
import '../../services/geo_location_service.dart';
import '../../models/models.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/clay_button.dart';
import '../../widgets/clay_header_banner.dart';

class ShareLocationPage extends ConsumerStatefulWidget {
  const ShareLocationPage({super.key});

  @override
  ConsumerState<ShareLocationPage> createState() => _ShareLocationPageState();
}

class _ShareLocationPageState extends ConsumerState<ShareLocationPage> {
  final _geoService = GeoLocationService();
  final _descriptionController = TextEditingController();
  final _customTitleController = TextEditingController();

  bool _isLoading = false;
  LocationData? _currentLocation;
  String _selectedStatus = 'Dalam Perjalanan';
  String? _selectedUnitId;
  List<String> _selectedRecipients = [];

  final List<String> _statusOptions = [
    'Dalam Perjalanan',
    'Pemeriksaan',
    'Mesyuarat',
    'Lawatan Tapak',
    'Latihan',
    'Rehat',
    'Selesai',
    'Lain-lain',
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _customTitleController.dispose();
    super.dispose();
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

  Future<void> _shareLocation() async {
    if (_currentLocation == null) return;

    final description = _descriptionController.text.trim();
    final customTitle = _selectedStatus == 'Lain-lain' ? _customTitleController.text.trim() : null;

    if (_selectedStatus == 'Lain-lain' && (customTitle == null || customTitle.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sila masukkan tajuk aktiviti')),
      );
      return;
    }

    if (_currentLocation!.isMocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi palsu dikesan. Tidak boleh kongsi lokasi.'),
          backgroundColor: ClayColors.clayRed,
        ),
      );
      return;
    }

    final recipients = await _showRecipientSelectionDialog();
    if (recipients == null) return;

    setState(() => _isLoading = true);

    final finalStatus = _selectedStatus == 'Lain-lain' ? (customTitle ?? 'Lain-lain') : _selectedStatus;

    await ref.read(locationProvider.notifier).shareLocation(
          latitude: _currentLocation!.latitude,
          longitude: _currentLocation!.longitude,
          address: _currentLocation!.address,
          status: finalStatus,
          activityTitle: finalStatus,
          activityDescription: description,
          customStatus: null,
          isMocked: _currentLocation!.isMocked,
          sharedWith: recipients,
        );

    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi berjaya dikongsi!'),
          backgroundColor: ClayColors.secondaryAccent,
        ),
      );
      _descriptionController.clear();
      _customTitleController.clear();
      _selectedRecipients.clear();
      setState(() => _selectedStatus = 'Dalam Perjalanan');
    }
  }

  Future<List<String>?> _showRecipientSelectionDialog() async {
    final unitState = ref.read(unitProvider);
    if (unitState.units.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tiada jabatan')),
      );
      return null;
    }

    final currentUser = ref.read(currentUserProvider);
    final userUnitId = currentUser?.unitId;
    _selectedUnitId = userUnitId;
    _selectedRecipients = [];

    return showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Pilih Penerima'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pilih Jabatan', style: ClayTypography.body),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedUnitId,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(ClayRadius.input)),
                  ),
                  dropdownColor: ClayColors.iconBackground,
                  style: ClayTypography.body,
                  items: unitState.units.map((unit) {
                    return DropdownMenuItem(value: unit.id, child: Text(unit.name, style: ClayTypography.body));
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      _selectedUnitId = value;
                      _selectedRecipients.clear();
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (_selectedUnitId != null) ...[
                  _buildRecipientSection(
                    title: 'Pegawai',
                    future: ref.read(unitServiceProvider).getUnitOfficers(_selectedUnitId!),
                    currentUser: currentUser,
                    setDialogState: setDialogState,
                  ),
                  const SizedBox(height: 16),
                  _buildRecipientSection(
                    title: 'Ketua Jabatan',
                    future: ref.read(unitServiceProvider).getUnitHeads(_selectedUnitId!),
                    currentUser: currentUser,
                    setDialogState: setDialogState,
                  ),
                  const SizedBox(height: 16),
                  _buildRecipientSection(
                    title: 'Pentadbir',
                    future: ref.read(unitServiceProvider).getUnitAdmins(_selectedUnitId!),
                    currentUser: currentUser,
                    setDialogState: setDialogState,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: _selectedRecipients.isEmpty ? null : () => Navigator.pop(context, _selectedRecipients),
              child: const Text('Kongsi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipientSection({
    required String title,
    required Future<List<UserModel>> future,
    required UserModel? currentUser,
    required StateSetter setDialogState,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: ClayTypography.body),
        const SizedBox(height: 8),
        FutureBuilder<List<UserModel>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Text('Tiada $title dalam jabatan ini', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary));
            }
            final users = snapshot.data!.where((user) => user.id != currentUser?.id).toList();
            if (users.isEmpty) {
              return Text('Tiada $title', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary));
            }
            return SizedBox(
              height: 120,
              child: ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  final isSelected = _selectedRecipients.contains(user.id);
                  return CheckboxListTile(
                    title: Text(user.name, style: ClayTypography.body),
                    subtitle: Text(user.designation ?? title, style: ClayTypography.bodySmall),
                    value: isSelected,
                    activeColor: ClayColors.primaryAccent,
                    onChanged: (value) {
                      setDialogState(() {
                        if (value == true) {
                          _selectedRecipients.add(user.id);
                        } else {
                          _selectedRecipients.remove(user.id);
                        }
                      });
                    },
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildClayField({
    required TextEditingController controller,
    required String label,
    String? hintText,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: ClayColors.iconBackground,
        borderRadius: BorderRadius.circular(ClayRadius.input),
        border: Border.all(color: ClayColors.borderColor, width: 0.5),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: ClayTypography.body,
        decoration: InputDecoration(
          labelText: label,
          hintText: hintText,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Kongsi Lokasi'),
        actions: [
          ClayHeaderAction(
            icon: Icons.refresh,
            semanticLabel: 'Muat semula',
            onPressed: _isLoading ? null : _getCurrentLocation,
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
              if (_currentLocation != null)
                _buildLocationCard(context, _currentLocation!)
              else
                ClayCard(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Mengesan lokasi...', style: ClayTypography.body.copyWith(color: ClayColors.textSecondary)),
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              const Text('Status', style: ClayTypography.sectionTitle),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: ClayColors.iconBackground,
                  borderRadius: BorderRadius.circular(ClayRadius.input),
                  border: Border.all(color: ClayColors.borderColor, width: 0.5),
                ),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedStatus,
                  style: ClayTypography.body,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Status',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  ),
                  dropdownColor: ClayColors.iconBackground,
                  items: _statusOptions.map((status) {
                    return DropdownMenuItem(
                      value: status,
                      child: Text(status, style: ClayTypography.body),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedStatus = value);
                    }
                  },
                ),
              ),
              if (_selectedStatus == 'Lain-lain') ...[
                const SizedBox(height: 16),
                _buildClayField(
                  controller: _customTitleController,
                  label: 'Tajuk aktiviti *',
                  hintText: 'Masukkan tajuk aktiviti',
                ),
              ],
              const SizedBox(height: 16),

              _buildClayField(
                controller: _descriptionController,
                label: 'Keterangan aktiviti',
                hintText: 'Terangkan aktiviti anda...',
                maxLines: 3,
              ),
              const SizedBox(height: 32),

              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else
                ClayButton(
                  text: 'Kongsi Lokasi',
                  icon: Icons.location_on,
                  onPressed: _currentLocation == null ? null : _shareLocation,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationCard(BuildContext context, LocationData location) {
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.my_location, color: ClayColors.secondaryAccent),
              SizedBox(width: 8),
              Text('Lokasi Anda', style: ClayTypography.sectionTitle),
            ],
          ),
          const SizedBox(height: 12),
          Text(location.address, style: ClayTypography.body),
          if (location.isMocked) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ClayColors.primaryAccent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning, size: 16, color: ClayColors.primaryAccent),
                  const SizedBox(width: 4),
                  Text(
                    'LOKASI PALSU',
                    style: ClayTypography.bodySmall.copyWith(color: ClayColors.primaryAccent, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
