// Directive Form Page - one-off instruction (Arahan / Arahan Khas YDP) with a deadline,
// e.g. "Periksa longkang dalam tempoh 3 hari". The system notifies YDP and the
// Ketua Jabatan automatically if it is not done by the deadline.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../theme/clay_theme.dart';
import '../../utils/time_helpers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/epantau_widgets.dart';

// Officers (and heads of department) the current user may assign to
final assignablePeopleProvider = FutureProvider.autoDispose<List<UserModel>>((ref) async {
  final user = ref.watch(currentUserProvider);
  final auth = ref.watch(authServiceProvider);
  final people = user?.isHeadOfUnit ?? false ? await auth.getUsersByUnit(user!.unitId ?? '') : await auth.getAllUsers();
  return people.where((u) => u.isActive && (u.isOfficer || u.isHeadOfUnit)).toList()..sort((a, b) => a.name.compareTo(b.name));
});

class DirectiveFormPage extends ConsumerStatefulWidget {
  const DirectiveFormPage({super.key});

  @override
  ConsumerState<DirectiveFormPage> createState() => _DirectiveFormPageState();
}

class _DirectiveFormPageState extends ConsumerState<DirectiveFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();

  String? _unitId;
  String? _officerId;
  String? _siteId;
  int _days = 3;
  late DateTime _due = _deadlineInDays(3);
  TaskPriority _priority = TaskPriority.medium;
  bool _requirePhoto = true;
  bool _saving = false;

  static DateTime _deadlineInDays(int days) {
    final d = DateTime.now().add(Duration(days: days));
    return DateTime(d.year, d.month, d.day, 17, 0);
  }

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    if (user?.isHeadOfUnit ?? false) _unitId = user!.unitId;
    if (user?.isYdp ?? false) _priority = TaskPriority.high;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final date = await showDatePicker(context: context, initialDate: _due, firstDate: now, lastDate: now.add(const Duration(days: 365)));
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_due));
    if (time == null) return;
    setState(() {
      _due = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _days = -1;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final people = ref.read(assignablePeopleProvider).valueOrNull ?? [];
    final sites = ref.read(sitesProvider).valueOrNull ?? [];
    final officer = people.where((p) => p.id == _officerId).firstOrNull;
    final site = sites.where((s) => s.id == _siteId).firstOrNull;
    if (officer == null) {
      showAppSnackBar(context, message: 'Sila pilih pegawai.', isError: true);
      return;
    }
    if (!_due.isAfter(DateTime.now())) {
      showAppSnackBar(context, message: 'Tarikh akhir mesti pada masa hadapan.', isError: true);
      return;
    }
    setState(() => _saving = true);
    final user = ref.read(currentUserProvider)!;
    final created = await ref.read(taskProvider.notifier).createTaskWithParams(
          title: _title.text.trim(),
          description: _description.text.trim(),
          assignedTo: officer.id,
          assignedToName: officer.name,
          unitId: officer.unitId ?? '',
          priority: _priority,
          siteId: site?.id,
          locationDescription: site == null ? _location.text.trim() : site.name,
          category: user.isYdp ? 'Arahan Khas YDP' : 'Arahan',
          dueDate: _due,
          requirePhoto: _requirePhoto,
          minPhotos: 1,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (created == null) {
      showAppSnackBar(context, message: ref.read(taskProvider).error ?? 'Gagal menyimpan.', isError: true);
      return;
    }
    showAppSnackBar(context, message: 'Arahan dihantar kepada ${officer.name}.');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final people = ref.watch(assignablePeopleProvider);
    final sites = ref.watch(sitesProvider);
    final units = ref.watch(allUnitsProvider);

    final visiblePeople = (people.valueOrNull ?? []).where((p) => _unitId == null || p.unitId == _unitId).toList();
    final visibleSites = (sites.valueOrNull ?? []).where((s) => _unitId == null || s.unitId == _unitId).toList();

    return BackgroundImage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(user?.isYdp ?? false ? 'Arahan Khas YDP' : 'Arahan Baharu')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              PanelCard(
                title: 'Arahan',
                child: Column(
                  children: [
                    TextFormField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Tugasan *', hintText: 'Contoh: Periksa longkang tersumbat di Jalan Besar'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _description,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Butiran arahan', alignLabelWithHint: true),
                    ),
                  ],
                ),
              ),
              PanelCard(
                title: 'Pegawai & Lokasi',
                child: Column(
                  children: [
                    if ((user?.seesAllUnits ?? false))
                      DropdownButtonFormField<String?>(
                        initialValue: _unitId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Jabatan'),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Semua jabatan')),
                          ...units.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name, overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) => setState(() {
                          _unitId = v;
                          _officerId = null;
                          _siteId = null;
                        }),
                      ),
                    if (user?.seesAllUnits ?? false) const SizedBox(height: 12),
                    people.isLoading
                        ? const LinearProgressIndicator()
                        : DropdownButtonFormField<String>(
                            initialValue: visiblePeople.any((p) => p.id == _officerId) ? _officerId : null,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Pegawai pelaksana *'),
                            items: visiblePeople
                                .map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name}${p.designation != null ? ' - ${p.designation}' : ''}', overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: (v) => setState(() => _officerId = v),
                          ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: visibleSites.any((s) => s.id == _siteId) ? _siteId : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Lokasi berdaftar (pilihan)'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Tiada / tulis lokasi sendiri')),
                        ...visibleSites.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))),
                      ],
                      onChanged: (v) => setState(() => _siteId = v),
                    ),
                    if (_siteId == null) ...[
                      const SizedBox(height: 12),
                      TextFormField(controller: _location, decoration: const InputDecoration(labelText: 'Keterangan lokasi', hintText: 'Contoh: Longkang hadapan Pasar Awam')),
                    ],
                  ],
                ),
              ),
              PanelCard(
                title: 'Tempoh Pelaksanaan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [1, 3, 7].map((d) => ChoiceChip(
                            label: Text(d == 1 ? 'Esok' : '$d hari'),
                            selected: _days == d,
                            onSelected: (_) => setState(() {
                              _days = d;
                              _due = _deadlineInDays(d);
                            }),
                          )).toList(),
                    ),
                    const SizedBox(height: 10),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event, color: ClayColors.primaryAccent),
                      title: Text('Tarikh akhir: ${formatDateWithDay(_due)}, ${formatTime(_due)}', style: ClayTypography.cardTitle),
                      subtitle: const Text('Notifikasi dihantar kepada YDP dan Ketua Jabatan jika tidak dilaksanakan.', style: ClayTypography.bodySmall),
                      trailing: TextButton(onPressed: _pickDue, child: const Text('Tukar')),
                    ),
                    const SizedBox(height: 4),
                    const Text('Keutamaan', style: ClayTypography.bodySmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: TaskPriority.values
                          .map((p) => ChoiceChip(label: Text(priorityLabel(p)), selected: _priority == p, onSelected: (_) => setState(() => _priority = p)))
                          .toList(),
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _requirePhoto,
                      title: const Text('Wajib gambar + GPS sebagai bukti'),
                      onChanged: (v) => setState(() => _requirePhoto = v),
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
                icon: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send),
                label: const Text('HANTAR ARAHAN', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
