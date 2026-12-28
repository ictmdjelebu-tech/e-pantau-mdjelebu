// Inspection Page - the officer's on-site flow (PERINGKAT 2):
//   MULA PEMANTAUAN -> GPS -> gambar -> keadaan + catatan -> masalah (isu susulan) -> HANTAR LAPORAN

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../config/app_config.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/api_client.dart';
import '../../services/geo_location_service.dart';
import '../../services/photo_service.dart';
import '../../theme/clay_theme.dart';
import '../../utils/error_helper.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';

class InspectionPage extends ConsumerStatefulWidget {
  final TaskModel task;

  const InspectionPage({super.key, required this.task});

  @override
  ConsumerState<InspectionPage> createState() => _InspectionPageState();
}

class _InspectionPageState extends ConsumerState<InspectionPage> {
  final _geo = GeoLocationService();
  final _notes = TextEditingController();
  final DateTime _startedAt = DateTime.now();

  LocationData? _location;
  String? _locationError;
  bool _locating = false;
  SiteModel? _site;

  final List<EncodedPhoto> _photos = [];
  SiteCondition? _condition;
  bool _hasProblem = false;
  final List<IssueDraft> _issues = [];
  bool _submitting = false;

  TaskModel get task => widget.task;
  int get _minPhotos => task.requirePhoto ? (task.minPhotos < 1 ? 1 : task.minPhotos) : 0;

  @override
  void initState() {
    super.initState();
    _captureLocation();
    _loadSite();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadSite() async {
    if (task.siteId == null) return;
    try {
      final sites = await ref.read(monitoringServiceProvider).getSites();
      final match = sites.where((s) => s.id == task.siteId);
      if (mounted && match.isNotEmpty) setState(() => _site = match.first);
    } catch (_) {
      // Distance hint is optional; the server computes the real distance.
    }
  }

  Future<void> _captureLocation() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final loc = await _geo.getCurrentPosition();
      if (!mounted) return;
      setState(() => _location = loc);
    } catch (e) {
      if (!mounted) return;
      setState(() => _locationError = ErrorHelper.formatErrorMessage(e.toString()));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  int? get _distance {
    if (_location == null || _site == null || !_site!.hasCoordinates) return null;
    return Geolocator.distanceBetween(_location!.latitude, _location!.longitude, _site!.latitude!, _site!.longitude!).round();
  }

  Future<void> _addPhoto({bool fromGallery = false}) async {
    if (_photos.length >= AppConfig.maxPhotosPerReport) {
      showAppSnackBar(context, message: 'Maksimum ${AppConfig.maxPhotosPerReport} gambar bagi setiap laporan.', isError: true);
      return;
    }
    try {
      final photo = await ref.read(photoServiceProvider).take(fromGallery: fromGallery);
      if (photo != null && mounted) setState(() => _photos.add(photo));
    } catch (e) {
      if (mounted) showAppSnackBar(context, message: 'Kamera tidak dapat dibuka: $e', isError: true);
    }
  }

  String? _validate() {
    if (task.requireGps && _location == null) return 'Lokasi GPS belum dikesan. Tekan "Kesan semula".';
    if (_location?.isMocked ?? false) return 'Lokasi palsu (mock GPS) dikesan. Laporan tidak boleh dihantar.';
    if (_photos.length < _minPhotos) return 'Sila ambil sekurang-kurangnya $_minPhotos gambar.';
    if (_condition == null) return 'Sila pilih keadaan lokasi.';
    if (_hasProblem && _issues.every((i) => i.title.trim().isEmpty)) return 'Sila nyatakan masalah yang ditemui.';
    return null;
  }

  Future<void> _submit() async {
    final problem = _validate();
    if (problem != null) {
      showAppSnackBar(context, message: problem, isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      final result = await ref.read(monitoringServiceProvider).submitReport(
            taskId: task.id,
            condition: _condition!,
            notes: _notes.text.trim(),
            photos: _photos,
            issues: _hasProblem ? _issues : const [],
            startedAt: _startedAt,
            latitude: _location?.latitude,
            longitude: _location?.longitude,
            accuracy: _location?.accuracy,
            isMocked: _location?.isMocked ?? false,
            address: _location?.address,
          );
      ref.read(taskProvider.notifier).applyUpdate(result.task);
      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          icon: Icon(result.task.completedLate ? Icons.history_toggle_off : Icons.check_circle,
              size: 48, color: result.task.completedLate ? StatusColors.orange : StatusColors.green),
          title: const Text('Laporan Dihantar'),
          content: Text(
            [
              result.task.completedLate ? 'Status: SELESAI (LEWAT).' : 'Status: SELESAI.',
              if (result.issues.isNotEmpty) '${result.issues.length} isu susulan telah direkodkan untuk tindakan Ketua Jabatan.',
              if (result.report.withinRadius == false) 'Nota: lokasi anda ${result.report.distanceMeters} m dari lokasi pemantauan.',
            ].join('\n\n'),
          ),
          actions: [ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, message: e.message, isError: true, duration: const Duration(seconds: 5));
    } catch (e) {
      if (mounted) showAppSnackBar(context, message: ErrorHelper.formatErrorMessage(e.toString()), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Pemantauan')),
        body: AbsorbPointer(
          absorbing: _submitting,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
            children: [
              _taskSummary(),
              _gpsPanel(),
              _photoPanel(),
              _reportPanel(),
              _problemPanel(),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded),
                label: Text(_submitting ? 'MENGHANTAR...' : 'HANTAR LAPORAN',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: StatusColors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _taskSummary() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(task.title, style: ClayTypography.sectionTitle.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (task.placeLabel.isNotEmpty) Text(task.placeLabel, style: ClayTypography.body.copyWith(fontSize: 13)),
          const SizedBox(height: 6),
          Text('Mula: ${formatTime(_startedAt)}  •  Tarikh akhir: ${formatDateTime(task.dueDate)}', style: ClayTypography.bodySmall),
          if (task.isOverdue) ...[
            const SizedBox(height: 8),
            const StatusPill(label: 'TARIKH AKHIR TELAH TAMAT - LAPORAN AKAN DIREKOD LEWAT', color: StatusColors.red, background: StatusColors.redBg, dense: true),
          ],
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(task.description, style: ClayTypography.body),
          ],
        ],
      ),
    );
  }

  Widget _step(int n, String title, {required bool done, Widget? action}) {
    return Row(
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: done ? StatusColors.green : ClayColors.iconBackground,
          child: done
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : Text('$n', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: ClayColors.secondaryAccent)),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: ClayTypography.sectionTitle.copyWith(fontWeight: FontWeight.w600))),
        if (action != null) action,
      ],
    );
  }

  Widget _gpsPanel() {
    final loc = _location;
    final distance = _distance;
    final radius = _site?.radiusMeters ?? 200;
    Widget body;
    if (_locating) {
      body = const Row(children: [
        SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        SizedBox(width: 10),
        Flexible(child: Text('Mengesan lokasi GPS...')),
      ]);
    } else if (loc == null) {
      body = Text(_locationError ?? 'Lokasi belum dikesan.', style: ClayTypography.body.copyWith(color: StatusColors.red));
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (loc.isMocked)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: StatusPill(label: 'LOKASI PALSU DIKESAN', color: StatusColors.red, background: StatusColors.redBg, icon: Icons.gpp_bad_outlined),
            ),
          Text(loc.address, style: ClayTypography.body.copyWith(fontSize: 13, color: ClayColors.textPrimary)),
          const SizedBox(height: 4),
          Text('${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}'
              '${loc.accuracy != null ? '  •  ketepatan ±${loc.accuracy!.round()} m' : ''}', style: ClayTypography.bodySmall),
          if (distance != null) ...[
            const SizedBox(height: 8),
            StatusPill(
              label: distance <= radius ? 'Anda berada di lokasi ($distance m)' : 'Anda $distance m dari lokasi pemantauan',
              color: distance <= radius ? StatusColors.green : StatusColors.orange,
              background: distance <= radius ? StatusColors.greenBg : StatusColors.orangeBg,
              icon: Icons.place,
            ),
          ],
        ],
      );
    }
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _step(1, 'Lokasi GPS${task.requireGps ? '' : ' (pilihan)'}',
              done: loc != null && !loc.isMocked,
              action: TextButton.icon(
                onPressed: _locating ? null : _captureLocation,
                icon: const Icon(Icons.my_location, size: 18),
                label: const Text('Kesan semula'),
              )),
          const SizedBox(height: 10),
          body,
        ],
      ),
    );
  }

  Widget _photoPanel() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _step(2, _minPhotos > 0 ? 'Gambar keadaan lokasi (min. $_minPhotos)' : 'Gambar (pilihan)', done: _photos.length >= _minPhotos && _photos.isNotEmpty),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._photos.asMap().entries.map((e) => _photoTile(e.key, e.value.bytes)),
              _addPhotoButton(),
            ],
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () => _addPhoto(fromGallery: true),
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: const Text('Pilih dari galeri'),
          ),
        ],
      ),
    );
  }

  Widget _photoTile(int index, Uint8List bytes) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(bytes, width: 92, height: 92, fit: BoxFit.cover),
        ),
        Positioned(
          right: 2,
          top: 2,
          child: Material(
            color: Colors.black54,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => _photos.removeAt(index)),
              child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.close, size: 16, color: Colors.white)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _addPhotoButton() {
    return Semantics(
      button: true,
      label: 'Ambil gambar',
      child: InkWell(
        onTap: _addPhoto,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: ClayColors.iconBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ClayColors.primaryAccent, width: 1.2),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.photo_camera, color: ClayColors.primaryAccent, size: 30),
              SizedBox(height: 4),
              Text('Ambil gambar', style: TextStyle(fontSize: 13, color: ClayColors.primaryAccent, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reportPanel() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _step(3, 'Laporan pemeriksaan', done: _condition != null),
          const SizedBox(height: 12),
          Text('Keadaan lokasi', style: ClayTypography.bodySmall.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SiteCondition.values.map((c) {
              final color = c == SiteCondition.baik ? StatusColors.green : (c == SiteCondition.sederhana ? StatusColors.orange : StatusColors.red);
              final selected = _condition == c;
              return ChoiceChip(
                label: Text(conditionLabels[c]!),
                selected: selected,
                selectedColor: color.withValues(alpha: 0.18),
                labelStyle: TextStyle(color: selected ? color : ClayColors.textPrimary, fontWeight: selected ? FontWeight.w700 : FontWeight.w400),
                side: BorderSide(color: selected ? color : ClayColors.borderColor),
                onSelected: (_) => setState(() {
                  _condition = c;
                  if (c == SiteCondition.perluTindakan && !_hasProblem) {
                    _hasProblem = true;
                    if (_issues.isEmpty) _issues.add(IssueDraft());
                  }
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _notes,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Catatan pemeriksaan',
              hintText: 'Contoh: Tandas bersih, bekalan air ada, sabun habis.',
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _problemPanel() {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _step(4, 'Masalah ditemui?', done: !_hasProblem || _issues.any((i) => i.title.trim().isNotEmpty)),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _hasProblem,
            title: const Text('Ada masalah yang perlu tindakan susulan'),
            subtitle: const Text('Contoh: paip rosak. Pemeriksaan tetap SELESAI, isu direkod untuk tindakan.', style: ClayTypography.bodySmall),
            onChanged: (v) => setState(() {
              _hasProblem = v;
              if (v && _issues.isEmpty) _issues.add(IssueDraft());
            }),
          ),
          if (_hasProblem) ...[
            ..._issues.asMap().entries.map((e) => _issueEditor(e.key, e.value)),
            TextButton.icon(
              onPressed: () => setState(() => _issues.add(IssueDraft())),
              icon: const Icon(Icons.add),
              label: const Text('Tambah masalah lain'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _issueEditor(int index, IssueDraft draft) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: StatusColors.redBg.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: StatusColors.red.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text('Masalah ${index + 1}', style: ClayTypography.cardTitle),
              const Spacer(),
              if (_issues.length > 1)
                IconButton(
                  tooltip: 'Buang',
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () => setState(() => _issues.removeAt(index)),
                ),
            ],
          ),
          TextFormField(
            initialValue: draft.title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Masalah', hintText: 'Contoh: Paip sinki rosak'),
            onChanged: (v) => setState(() => draft.title = v),
          ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: draft.description,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Butiran (pilihan)'),
            onChanged: (v) => draft.description = v,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Tahap:', style: ClayTypography.bodySmall),
              ...IssueSeverity.values.map((s) => ChoiceChip(
                    label: Text(issueSeverityLabels[s]!),
                    selected: draft.severity == s,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => draft.severity = s),
                  )),
            ],
          ),
        ],
      ),
    );
  }
}
