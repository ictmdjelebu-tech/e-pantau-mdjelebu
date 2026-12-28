import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/auth_provider.dart';
import 'services/api_client.dart';
import 'models/models.dart';
import 'pages/auth/change_password_page.dart';
import 'pages/auth/login_page.dart';
import 'pages/officer/officer_shell.dart';
import 'pages/head_of_unit/hou_shell.dart';
import 'pages/admin/admin_shell.dart';
import 'pages/ydp/ydp_shell.dart';

/// RoleBasedShell - Routes users to appropriate shell based on their role
class RoleBasedShell extends ConsumerWidget {
  const RoleBasedShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    // Restoring a saved session
    if (authState.isLoading && authState.user == null && ApiClient.instance.token != null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Not authenticated - show login
    if (!authState.isAuthenticated) {
      return const LoginPage();
    }

    final user = authState.user!;

    // Accounts created by an admin start with a temporary password.
    if (user.mustChangePassword) {
      return const ChangePasswordPage(forced: true);
    }

    switch (user.role) {
      case UserRole.officer:
        return const OfficerShell();
      case UserRole.headOfUnit:
        return const HeadOfUnitShell();
      case UserRole.ydp:
        return const YdpShell();
      case UserRole.admin:
        return const AdminShell();
    }
  }
}
