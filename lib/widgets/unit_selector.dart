// Unit Selector - Dropdown widget for selecting organizational units

import 'package:flutter/material.dart';
import '../models/models.dart';

class UnitSelector extends StatelessWidget {
  final List<UnitModel> units;
  final String? selectedUnitId;
  final ValueChanged<String?> onUnitChanged;
  final String? label;

  const UnitSelector({
    super.key,
    required this.units,
    required this.selectedUnitId,
    required this.onUnitChanged,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    if (units.isEmpty) {
      return const Center(child: Text('Tiada jabatan'));
    }

    return DropdownButtonFormField<String>(
      initialValue: selectedUnitId,
      decoration: InputDecoration(
        labelText: label ?? 'Pilih Jabatan',
        border: const OutlineInputBorder(),
      ),
      items: units.map((unit) {
        return DropdownMenuItem<String>(
          value: unit.id,
          child: Text(unit.name),
        );
      }).toList(),
      onChanged: onUnitChanged,
    );
  }
}
