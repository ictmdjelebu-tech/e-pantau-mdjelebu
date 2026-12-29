// Schedules Page - PERINGKAT 1 (Penetapan Tugasan): recurring monitoring schedules
// (Jadual) and the monitoring sites (Lokasi) they point to. Saving a schedule makes
// the server generate the task instances automatically.

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/api_client.dart';
import '../../services/geo_location_service.dart';
import '../../theme/clay_theme.dart';
import '../../utils/error_helper.dart';
import '../../utils/json_utils.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';
import 'directive_form_page.dart' show assignablePeopleProvider;

class SchedulesPage extends ConsumerWidget {
  const SchedulesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Jadual & Lokasi'),
          actions: [
            IconButton(
              tooltip: 'Muat semula',
              icon: const Icon(Icons.refresh),
              onPressed: () {
                ref.invalidate(schedulesProvider);
                ref.invalidate(sitesProvider);
              },
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Jadual Pemantauan'), Tab(text: 'Lokasi')]),
        ),
        body: const TabBarView(children: [_ScheduleList(), _SiteList()]),
      ),
    );
  }
}

class _ScheduleList extends ConsumerWidget {
  const _ScheduleList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedules = ref.watch(schedulesProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newSchedule',
        icon: const Icon(Icons.add),
        label: const Text('Jadual Baharu'),
        onPressed: () => _openForm(context, ref, null),
      ),
      body: schedules.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyMessage(icon: Icons.error_outline, message: ErrorHelper.formatErrorMessage(e.toString())),
        data: (list) => list.isEmpty
            ? const EmptyMessage(
                icon: Icons.event_note_outlined,
                message: 'Belum ada jadual pemantauan.\nContoh: Pemeriksaan Tandas Awam, 2 kali seminggu (Isnin & Khamis).',
              )
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(schedulesProvider),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final s = list[i];
                    return ClayCard(
                      onTap: () => _openForm(context, ref, s),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: ClayColors.iconBackground, borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.event_repeat, color: ClayColors.primaryAccent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.title, style: ClayTypography.cardTitle.copyWith(fontWeight: FontWeight.w600)),
                                if (s.siteName.isNotEmpty) Text(s.siteName, style: ClayTypography.bodySmall),
                                const SizedBox(height: 4),
                                Text(s.frequencyLabel, style: ClayTypography.bodySmall.copyWith(color: ClayColors.textPrimary)),
                                Text('Pegawai: ${s.assignedToName}', style: ClayTypography.bodySmall),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: ClayColors.textSecondary),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref, ScheduleModel? s) async {
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ScheduleFormPage(schedule: s)));
    if (saved == true) {
      ref.invalidate(schedulesProvider);
      ref.read(taskProvider.notifier).refresh();
    }
  }
}

class _SiteList extends ConsumerWidget {
  const _SiteList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sites = ref.watch(sitesProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newSite',
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Lokasi Baharu'),
        onPressed: () => _openForm(context, ref, null),
      ),
      body: sites.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyMessage(icon: Icons.error_outline, message: ErrorHelper.formatErrorMessage(e.toString())),
        data: (list) => list.isEmpty
            ? const EmptyMessage(icon: Icons.place_outlined, message: 'Belum ada lokasi pemantauan.\nDaftar lokasi dahulu, contohnya Tandas Awam Kuala Klawang.')
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(sitesProvider),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final s = list[i];
                    return ClayCard(
                      onTap: () => _openForm(context, ref, s),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: ClayColors.iconBackground, borderRadius: BorderRadius.circular(12)),
                            child: Icon(s.hasCoordinates ? Icons.place : Icons.location_off_outlined, color: ClayColors.primaryAccent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.name, style: ClayTypography.cardTitle.copyWith(fontWeight: FontWeight.w600)),
                                Text([s.category, s.address].where((x) => x.isNotEmpty).join(' • '), style: ClayTypography.bodySmall),
                                Text(s.hasCoordinates ? 'GPS ditetapkan • radius ${s.radiusMeters} m' : 'Koordinat GPS belum ditetapkan',
                                    style: ClayTypography.metadata.copyWith(color: s.hasCoordinates ? StatusColors.green : StatusColors.orange)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: ClayColors.textSecondary),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref, SiteModel? s) async {
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => SiteFormPage(site: s)));
    if (saved == true) ref.invalidate(sitesProvider);
  }
}

// ===========================================================================
// Schedule form
// ===========================================================================

class ScheduleFormPage extends ConsumerStatefulWidget {
  final ScheduleModel? schedule;

  const ScheduleFormPage({super.key, this.schedule});

  @override
  ConsumerState<ScheduleFormPage> createState() => _ScheduleFormPageState();
}

class _ScheduleFormPageState extends ConsumerState<ScheduleFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.schedule?.title ?? '');
  late final _description = TextEditingController(text: widget.schedule?.description ?? '');
  late String _category = widget.schedule?.category ?? '';
  late String? _siteId = (widget.schedule?.siteId.isEmpty ?? true) ? null : widget.schedule!.siteId;
  late String? _officerId = widget.schedule?.assignedTo;
  late ScheduleFrequency _frequency = widget.schedule?.frequency ?? ScheduleFrequency.weekly;
  late final Set<int> _days = {...(widget.schedule?.daysOfWeek ?? const [1, 4])};
  late int _dayOfMonth = widget.schedule?.dayOfMonth ?? 1;
  late TimeOfDay _dueTime = _parseTime(widget.schedule?.dueTime ?? '17:00');
  late DateTime _startDate = DateTime.tryParse(widget.schedule?.startDate ?? '') ?? DateTime.now();
  late DateTime? _endDate = DateTime.tryParse(widget.schedule?.endDate ?? '');
  late bool _requirePhoto = widget.schedule?.requirePhoto ?? true;
  late int _minPhotos = (widget.schedule?.minPhotos ?? 1).clamp(1, 5);
  late bool _requireGps = widget.schedule?.requireGps ?? true;
  late TaskPriority _priority = widget.schedule?.priority ?? TaskPriority.medium;
  bool _saving = false;

  bool get _isEdit => widget.schedule != null;

  static TimeOfDay _parseTime(String s) {
    final parts = s.split(':');
    return TimeOfDay(hour: int.tryParse(parts[0]) ?? 17, minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0);
  }

  String get _dueTimeText => '${_dueTime.hour.toString().padLeft(2, '0')}:${_dueTime.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_officerId == null) {
      showAppSnackBar(context, message: 'Sila pilih pegawai bertugas.', isError: true);
      return;
    }
    if (_frequency == ScheduleFrequency.weekly && _days.isEmpty) {
      showAppSnackBar(context, message: 'Pilih sekurang-kurangnya satu hari pemantauan.', isError: true);
      return;
    }
    String? reason;
    if (_isEdit && _officerId != widget.schedule!.assignedTo) {
      reason = await askReason(context, title: 'Sebab tukar pegawai', hint: 'Contoh: Pertukaran tugas');
      if (reason == null) return;
    }
    final site = (ref.read(sitesProvider).valueOrNull ?? []).where((s) => s.id == _siteId).firstOrNull;
    final schedule = ScheduleModel(
      id: widget.schedule?.id ?? '',
      title: _title.text.trim(),
      category: _category.isNotEmpty ? _category : (site?.category ?? ''),
      description: _description.text.trim(),
      siteId: _siteId ?? '',
      siteName: site?.name ?? '',
      unitId: site?.unitId ?? '',
      assignedTo: _officerId!,
      frequency: _frequency,
      daysOfWeek: _days.toList()..sort(),
      dayOfMonth: _dayOfMonth,
      dueTime: _dueTimeText,
      startDate: ymd(_startDate),
      endDate: _endDate == null ? null : ymd(_endDate!),
      requirePhoto: _requirePhoto,
      minPhotos: _requirePhoto ? _minPhotos : 0,
      requireGps: _requireGps,
      priority: _priority,
      isActive: true,
    );
    setState(() => _saving = true);
    try {
      final (_, generated) = await ref.read(monitoringServiceProvider).saveSchedule(schedule, reason: reason);
      if (!mounted) return;
      showAppSnackBar(context, message: generated > 0 ? 'Jadual disimpan. $generated tugasan dijana.' : 'Jadual disimpan.');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deactivate() async {
    final reason = await askReason(context, title: 'Hentikan jadual ini?', hint: 'Sebab (contoh: lokasi ditutup)');
    if (reason == null) return;
    try {
      await ref.read(monitoringServiceProvider).deleteSchedule(widget.schedule!.id, reason: reason);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sites = ref.watch(sitesProvider).valueOrNull ?? [];
    final people = ref.watch(assignablePeopleProvider);
    final site = sites.where((s) => s.id == _siteId).firstOrNull;
    final officers = (people.valueOrNull ?? []).where((p) => site == null || p.unitId == site.unitId).toList();

    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_isEdit ? 'Kemas Kini Jadual' : 'Jadual Baharu'),
          actions: [
            if (_isEdit) IconButton(tooltip: 'Hentikan jadual', icon: const Icon(Icons.stop_circle_outlined), onPressed: _deactivate),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              PanelCard(
                title: 'Tugasan',
                child: Column(
                  children: [
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Tugasan *', hintText: 'Contoh: Pemeriksaan Tandas Awam'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: siteCategories.contains(_category) ? _category : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: siteCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (v) => setState(() => _category = v ?? ''),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: sites.any((s) => s.id == _siteId) ? _siteId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Lokasi *'),
                      items: sites.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))).toList(),
                      validator: (v) => v == null ? 'Pilih lokasi (daftar di tab Lokasi jika belum ada)' : null,
                      onChanged: (v) => setState(() {
                        _siteId = v;
                        final s = sites.where((x) => x.id == v).firstOrNull;
                        if (_category.isEmpty && s != null && siteCategories.contains(s.category)) _category = s.category;
                      }),
                    ),
                    const SizedBox(height: 12),
                    people.isLoading
                        ? const LinearProgressIndicator()
                        : DropdownButtonFormField<String>(
                            initialValue: officers.any((p) => p.id == _officerId) ? _officerId : null,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Pegawai bertugas *'),
                            items: officers.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(),
                            onChanged: (v) => setState(() => _officerId = v),
                          ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _description,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Perkara yang perlu diperiksa (pilihan)', alignLabelWithHint: true),
                    ),
                  ],
                ),
              ),
              PanelCard(
                title: 'Kekerapan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<ScheduleFrequency>(
                      segments: const [
                        ButtonSegment(value: ScheduleFrequency.daily, label: Text('Harian')),
                        ButtonSegment(value: ScheduleFrequency.weekly, label: Text('Mingguan')),
                        ButtonSegment(value: ScheduleFrequency.monthly, label: Text('Bulanan')),
                      ],
                      selected: {_frequency},
                      onSelectionChanged: (s) => setState(() => _frequency = s.first),
                    ),
                    const SizedBox(height: 12),
                    if (_frequency == ScheduleFrequency.weekly) ...[
                      const Text('Hari pemantauan', style: ClayTypography.bodySmall),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: weekdayNames.entries
                            .map((e) => FilterChip(
                                  label: Text(e.value),
                                  selected: _days.contains(e.key),
                                  onSelected: (on) => setState(() => on ? _days.add(e.key) : _days.remove(e.key)),
                                ))
                            .toList(),
                      ),
                    ],
                    if (_frequency == ScheduleFrequency.monthly)
                      DropdownButtonFormField<int>(
                        initialValue: _dayOfMonth,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Hari dalam bulan'),
                        items: List.generate(31, (i) => i + 1).map((d) => DropdownMenuItem(value: d, child: Text('Hari ke-$d'))).toList(),
                        onChanged: (v) => setState(() => _dayOfMonth = v ?? 1),
                      ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.schedule, color: ClayColors.primaryAccent),
                      title: Text('Mesti selesai sebelum $_dueTimeText', style: ClayTypography.cardTitle),
                      subtitle: const Text('Peringatan dihantar sebelum tamat tempoh. Jika lewat, YDP dan Ketua Jabatan dimaklumkan.', style: ClayTypography.bodySmall),
                      trailing: TextButton(
                        onPressed: () async {
                          final t = await showTimePicker(context: context, initialTime: _dueTime);
                          if (t != null) setState(() => _dueTime = t);
                        },
                        child: const Text('Tukar'),
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.today, color: ClayColors.primaryAccent),
                      title: Text('Tarikh mula: ${formatDate(_startDate)}', style: ClayTypography.cardTitle),
                      trailing: TextButton(
                        onPressed: () async {
                          final d = await showDatePicker(context: context, initialDate: _startDate, firstDate: DateTime(2024), lastDate: DateTime(2035));
                          if (d != null) setState(() => _startDate = d);
                        },
                        child: const Text('Tukar'),
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_busy, color: ClayColors.primaryAccent),
                      title: Text(_endDate == null ? 'Tiada tarikh tamat' : 'Tarikh tamat: ${formatDate(_endDate)}', style: ClayTypography.cardTitle),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_endDate != null) IconButton(tooltip: 'Buang', icon: const Icon(Icons.clear), onPressed: () => setState(() => _endDate = null)),
                          TextButton(
                            onPressed: () async {
                              final d = await showDatePicker(context: context, initialDate: _endDate ?? _startDate.add(const Duration(days: 90)), firstDate: _startDate, lastDate: DateTime(2035));
                              if (d != null) setState(() => _endDate = d);
                            },
                            child: const Text('Tetapkan'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              PanelCard(
                title: 'Bukti Diperlukan',
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _requirePhoto,
                      title: const Text('Gambar pemeriksaan'),
                      onChanged: (v) => setState(() => _requirePhoto = v),
                    ),
                    if (_requirePhoto)
                      Row(
                        children: [
                          const Expanded(child: Text('Bilangan minimum gambar')),
                          IconButton(onPressed: _minPhotos > 1 ? () => setState(() => _minPhotos--) : null, icon: const Icon(Icons.remove_circle_outline)),
                          Text('$_minPhotos', style: ClayTypography.cardTitle),
                          IconButton(onPressed: _minPhotos < 5 ? () => setState(() => _minPhotos++) : null, icon: const Icon(Icons.add_circle_outline)),
                        ],
                      ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _requireGps,
                      title: const Text('Lokasi GPS semasa laporan dihantar'),
                      onChanged: (v) => setState(() => _requireGps = v),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        children: TaskPriority.values
                            .map((p) => ChoiceChip(label: Text(priorityLabel(p)), selected: _priority == p, onSelected: (_) => setState(() => _priority = p)))
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
                label: const Text('SIMPAN JADUAL', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Site form
// ===========================================================================

class SiteFormPage extends ConsumerStatefulWidget {
  final SiteModel? site;

  const SiteFormPage({super.key, this.site});

  @override
  ConsumerState<SiteFormPage> createState() => _SiteFormPageState();
}

class _SiteFormPageState extends ConsumerState<SiteFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _mapController = MapController();
  late final _name = TextEditingController(text: widget.site?.name ?? '');
  late final _address = TextEditingController(text: widget.site?.address ?? '');
  late final _lat = TextEditingController(text: widget.site?.latitude?.toString() ?? '');
  late final _lng = TextEditingController(text: widget.site?.longitude?.toString() ?? '');
  late final _notes = TextEditingController(text: widget.site?.notes ?? '');
  late String _category = widget.site?.category ?? '';
  late int _radius = widget.site?.radiusMeters ?? 200;
  late String? _unitId = widget.site?.unitId;
  bool _locating = false;
  bool _saving = false;

  // Koordinat lalai: Kuala Klawang, Jelebu
  static const LatLng _defaultCenter = LatLng(2.9378, 102.0754);

  LatLng? get _selectedPoint {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (lat != null && lng != null && lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180) {
      return LatLng(lat, lng);
    }
    return null;
  }

  void _setPoint(LatLng point, {bool moveMap = false}) {
    setState(() {
      _lat.text = point.latitude.toStringAsFixed(6);
      _lng.text = point.longitude.toStringAsFixed(6);
    });
    if (moveMap) {
      _mapController.move(point, 16.5);
    }
  }

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _unitId ??= user?.unitId;
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _lat, _lng, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final loc = await GeoLocationService().getCurrentPosition();
      if (loc == null || !mounted) return;
      setState(() {
        _lat.text = loc.latitude.toStringAsFixed(6);
        _lng.text = loc.longitude.toStringAsFixed(6);
        if (_address.text.trim().isEmpty) _address.text = loc.address;
      });
      _mapController.move(LatLng(loc.latitude, loc.longitude), 16.5);
    } catch (e) {
      if (mounted) showAppSnackBar(context, message: ErrorHelper.formatErrorMessage(e.toString()), isError: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_unitId == null || _unitId!.isEmpty) {
      showAppSnackBar(context, message: 'Sila pilih jabatan.', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(monitoringServiceProvider).saveSite(SiteModel(
            id: widget.site?.id ?? '',
            name: _name.text.trim(),
            category: _category,
            address: _address.text.trim(),
            latitude: double.tryParse(_lat.text.trim()),
            longitude: double.tryParse(_lng.text.trim()),
            radiusMeters: _radius,
            unitId: _unitId!,
            notes: _notes.text.trim(),
          ));
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showConfirmationDialog(context,
        title: 'Nyahaktif lokasi?', message: 'Lokasi tidak akan dipaparkan lagi. Rekod lama dikekalkan.', confirmText: 'Nyahaktif', cancelText: 'Batal', isDangerous: true);
    if (!ok) return;
    try {
      await ref.read(monitoringServiceProvider).deleteSite(widget.site!.id);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true);
    }
  }

  String? _coord(String? v, double min, double max) {
    if (v == null || v.trim().isEmpty) return null;
    final d = double.tryParse(v.trim());
    if (d == null || d < min || d > max) return 'Nilai tidak sah';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final units = ref.watch(allUnitsProvider);

    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(widget.site == null ? 'Lokasi Baharu' : 'Kemas Kini Lokasi'),
          actions: [if (widget.site != null) IconButton(tooltip: 'Nyahaktif', icon: const Icon(Icons.delete_outline), onPressed: _delete)],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              PanelCard(
                child: Column(
                  children: [
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Nama lokasi *', hintText: 'Contoh: Tandas Awam Kuala Klawang'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: siteCategories.contains(_category) ? _category : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: siteCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (v) => setState(() => _category = v ?? ''),
                    ),
                    if (user?.seesAllUnits ?? false) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: units.any((u) => u.id == _unitId) ? _unitId : null,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Jabatan bertanggungjawab *'),
                        items: units.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name, overflow: TextOverflow.ellipsis))).toList(),
                        onChanged: (v) => setState(() => _unitId = v),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Alamat')),
                  ],
                ),
              ),
              PanelCard(
                title: 'Koordinat GPS (OpenStreetMap)',
                action: TextButton.icon(
                  onPressed: _locating ? null : _useCurrentLocation,
                  icon: _locating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location, size: 18),
                  label: const Text('Guna lokasi semasa'),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Klik atau ketik di atas peta di bawah untuk menetapkan pin lokasi secara automatik.', style: ClayTypography.bodySmall),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        height: 280,
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _selectedPoint ?? _defaultCenter,
                            initialZoom: _selectedPoint != null ? 16.5 : 14.0,
                            onTap: (_, point) => _setPoint(point),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'my.gov.mdjelebu.epantau',
                            ),
                            if (_selectedPoint != null) ...[
                              CircleLayer(
                                circles: [
                                  CircleMarker(
                                    point: _selectedPoint!,
                                    radius: _radius.toDouble(),
                                    useRadiusInMeter: true,
                                    color: ClayColors.primaryAccent.withValues(alpha: 0.18),
                                    borderColor: ClayColors.primaryAccent,
                                    borderStrokeWidth: 2,
                                  ),
                                ],
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: _selectedPoint!,
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.topCenter,
                                    child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _lat,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            decoration: const InputDecoration(labelText: 'Latitud'),
                            validator: (v) => _coord(v, -90, 90),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _lng,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                            decoration: const InputDecoration(labelText: 'Longitud'),
                            validator: (v) => _coord(v, -180, 180),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Radius pengesahan: $_radius m', style: ClayTypography.cardTitle),
                    Slider(
                      value: _radius.toDouble(),
                      min: 50,
                      max: 1000,
                      divisions: 19,
                      label: '$_radius m',
                      onChanged: (v) => setState(() => _radius = v.round()),
                    ),
                    TextFormField(controller: _notes, decoration: const InputDecoration(labelText: 'Catatan (pilihan)')),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save),
                label: const Text('SIMPAN LOKASI', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}