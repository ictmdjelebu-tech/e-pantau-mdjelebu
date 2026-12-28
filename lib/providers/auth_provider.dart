// Auth Provider - Riverpod state management for authentication

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

// Auth state
class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.error,
  });

  AuthState copyWith({
    UserModel? user,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  bool get isAuthenticated => user != null;
  bool get isAdmin => user?.isAdmin ?? false;
  bool get isYdp => user?.isYdp ?? false;
  bool get isHeadOfUnit => user?.isHeadOfUnit ?? false;
  bool get isOfficer => user?.isOfficer ?? false;
}

// Auth notifier
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;

  AuthNotifier(this._authService) : super(const AuthState()) {
    ApiClient.instance.onUnauthorized = () {
      if (mounted && state.user != null) {
        state = const AuthState(error: 'Sesi tamat. Sila log masuk semula.');
      }
    };
    _init();
  }

  Future<void> _init() async {
    if (!_authService.hasSession) return;
    state = state.copyWith(isLoading: true);
    try {
      final user = await _authService.getCurrentUser();
      state = AuthState(user: user, isLoading: false);
    } catch (e) {
      state = AuthState(error: e.toString(), isLoading: false);
    }
  }

  Future<void> signIn(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _authService.signIn(email: email.trim(), password: password);
      state = AuthState(user: user, isLoading: false);
    } catch (e) {
      state = AuthState(error: e.toString(), isLoading: false);
    }
  }

  /// Self-registration. Returns true when the request was accepted
  /// (the account stays inactive until an admin activates it).
  Future<bool> register({
    required String email,
    required String password,
    required String name,
    String? unitId,
    String? phoneNumber,
    String? employeeId,
    String? designation,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _authService.register(
        email: email.trim(),
        password: password,
        name: name,
        unitId: unitId,
        phoneNumber: phoneNumber,
        employeeId: employeeId,
        designation: designation,
      );
      state = const AuthState(isLoading: false);
      return true;
    } catch (e) {
      state = AuthState(error: e.toString(), isLoading: false);
      return false;
    }
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true);
    await _authService.signOut();
    state = const AuthState(isLoading: false);
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    if (state.user == null) return;
    try {
      final updatedUser = await _authService.updateProfile(state.user!.id, data);
      state = AuthState(user: updatedUser, isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    await _authService.changePassword(currentPassword, newPassword);
    if (state.user != null) {
      state = AuthState(user: state.user!.copyWith(mustChangePassword: false));
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

// Providers
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthNotifier(authService);
});

// Convenience providers
final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authProvider).user;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isAuthenticated;
});

final isAdminProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isAdmin;
});

final isHeadOfUnitProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isHeadOfUnit;
});

final isOfficerProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isOfficer;
});

final userUnitIdProvider = Provider<String?>((ref) {
  return ref.watch(currentUserProvider)?.unitId;
});
