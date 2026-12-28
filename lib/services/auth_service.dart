// Auth Service - login, sessions and user management via the e-PANTAU API

import '../models/models.dart';
import 'api_client.dart';

class AuthService {
  final ApiClient _api;

  AuthService([ApiClient? api]) : _api = api ?? ApiClient.instance;

  bool get hasSession => _api.token != null;

  // Restores the signed-in user from the saved session token, if still valid.
  Future<UserModel?> getCurrentUser() async {
    if (_api.token == null) return null;
    try {
      final data = await _api.call('auth.me');
      return data == null ? null : UserModel.fromJson(Map<String, dynamic>.from(data));
    } on ApiException catch (e) {
      if (e.isAuthError) return null;
      rethrow;
    }
  }

  Future<UserModel?> getUser(String userId) async {
    final data = await _api.call('users.get', {'id': userId});
    return data == null ? null : UserModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<UserModel> signIn({required String email, required String password}) async {
    final data = Map<String, dynamic>.from(await _api.call('auth.login', {'email': email, 'password': password}));
    await _api.setToken(data['token'] as String);
    return UserModel.fromJson(Map<String, dynamic>.from(data['user']));
  }

  /// Self-registration: creates an inactive officer account that an admin must activate.
  Future<void> register({
    required String email,
    required String password,
    required String name,
    String? unitId,
    String? phoneNumber,
    String? employeeId,
    String? designation,
  }) async {
    await _api.call('auth.register', {
      'email': email,
      'password': password,
      'name': name,
      'unitId': unitId,
      'phoneNumber': phoneNumber,
      'employeeId': employeeId,
      'designation': designation,
    });
  }

  Future<void> signOut() async {
    try {
      await _api.call('auth.logout');
    } catch (_) {
      // Token is cleared locally regardless.
    }
    await _api.setToken(null);
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    await _api.call('auth.changePassword', {'currentPassword': currentPassword, 'newPassword': newPassword});
  }

  Future<UserModel> updateProfile(String userId, Map<String, dynamic> data) async {
    final res = await _api.call('users.update', {...data, 'id': userId});
    return UserModel.fromJson(Map<String, dynamic>.from(res));
  }

  Future<void> updateLastLocation(String userId, UserLocation location) async {
    await _api.call('users.updateLocation', {'lastLocation': location.toJson()});
  }

  // ---------- admin ----------

  Future<UserModel> createUser({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? unitId,
    String? phoneNumber,
    String? employeeId,
    String? designation,
  }) async {
    final res = await _api.call('users.create', {
      'email': email,
      'password': password,
      'name': name,
      'role': UserModel.roleToString(role),
      'unitId': unitId,
      'phoneNumber': phoneNumber,
      'employeeId': employeeId,
      'designation': designation,
    });
    return UserModel.fromJson(Map<String, dynamic>.from(res));
  }

  /// Sends a 6-digit code to [email] if it belongs to an active account. The server gives
  /// the same answer either way. Returns how many minutes the code is valid.
  Future<int> requestPasswordReset(String email) async {
    final res = await _api.call('auth.requestReset', {'email': email.trim()});
    final minutes = res is Map ? res['minutes'] : null;
    return minutes is num ? minutes.toInt() : 15;
  }

  /// Sets a new password with the e-mailed code. Signs the account out on every device.
  Future<void> confirmPasswordReset(String email, String code, String newPassword) async {
    await _api.call('auth.confirmReset', {'email': email.trim(), 'code': code.trim(), 'newPassword': newPassword});
  }

  Future<List<UserModel>> getAllUsers() async {
    return mapList(await _api.call('users.list'), UserModel.fromJson);
  }

  Future<List<UserModel>> getUsersByRole(String role) async {
    return mapList(await _api.call('users.list', {'role': role, 'activeOnly': true}), UserModel.fromJson);
  }

  Future<List<UserModel>> getUsersByUnit(String unitId) async {
    return mapList(await _api.call('users.list', {'unitId': unitId, 'activeOnly': true}), UserModel.fromJson);
  }

  // Deactivates the account (history is kept).
  Future<void> deleteUser(String userId) async {
    await _api.call('users.delete', {'id': userId});
  }
}
