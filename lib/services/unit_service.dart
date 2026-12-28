// Unit Service - departments (Jabatan) via the e-PANTAU API

import '../models/models.dart';
import 'api_client.dart';

class UnitService {
  final ApiClient _api;

  UnitService([ApiClient? api]) : _api = api ?? ApiClient.instance;

  Future<List<UnitModel>> getAllUnits() async {
    return mapList(await _api.call('units.list'), UnitModel.fromJson);
  }

  Future<UnitModel?> getUnit(String unitId) async {
    final data = await _api.call('units.get', {'id': unitId});
    return data == null ? null : UnitModel.fromJson(Map<String, dynamic>.from(data));
  }

  Map<String, dynamic> _unitParams(UnitModel unit) => {
        if (unit.id.isNotEmpty) 'id': unit.id,
        'name': unit.name,
        'code': unit.code,
        'description': unit.description,
        'headOfUnitId': unit.headOfUnitId,
        'location': unit.location?.toJson(),
        'isActive': unit.isActive,
      };

  Future<UnitModel> createUnit(UnitModel unit) async {
    final data = await _api.call('units.save', _unitParams(unit));
    return UnitModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> updateUnit(UnitModel unit) async {
    await _api.call('units.save', _unitParams(unit));
  }

  // Soft delete
  Future<void> deleteUnit(String unitId) async {
    await _api.call('units.delete', {'id': unitId});
  }

  Future<List<UserModel>> _usersInUnit(String unitId, String role) async {
    return mapList(
      await _api.call('users.list', {'unitId': unitId, 'role': role, 'activeOnly': true}),
      UserModel.fromJson,
    );
  }

  Future<List<UserModel>> getUnitOfficers(String unitId) => _usersInUnit(unitId, 'officer');

  Future<UserModel?> getUnitHead(String unitId) async {
    final heads = await getUnitHeads(unitId);
    return heads.isEmpty ? null : heads.first;
  }

  Future<List<UserModel>> getUnitHeads(String unitId) => _usersInUnit(unitId, 'head_of_unit');

  Future<List<UserModel>> getUnitAdmins(String unitId) => _usersInUnit(unitId, 'admin');
}
