import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Route guard to check authentication
bool requireAuth(WidgetRef ref, BuildContext context) {
  final authState = ref.read(authProvider);
  if (!authState.isAuthenticated) {
    context.go('/login');
    return false;
  }
  return true;
}

/// Route guard to check specific role
bool requireRole(WidgetRef ref, BuildContext context, List<String> allowedRoles) {
  if (!requireAuth(ref, context)) return false;
  
  final user = ref.read(authProvider).user;
  if (user == null || !allowedRoles.contains(user.role)) {
    // Redirect to appropriate dashboard based on role
    final role = user?.role ?? '';
    switch (role) {
      case 'superadmin':
        context.go('/superadmin/dashboard');
        break;
      case 'admin':
        context.go('/admin/dashboard');
        break;
      case 'warden':
        context.go('/warden/dashboard');
        break;
      case 'student':
        context.go('/student/dashboard');
        break;
      default:
        context.go('/login');
    }
    return false;
  }
  return true;
}

/// SuperAdmin only guard
bool requireSuperAdmin(WidgetRef ref, BuildContext context) {
  return requireRole(ref, context, ['superadmin']);
}

/// Admin only guard
bool requireAdmin(WidgetRef ref, BuildContext context) {
  return requireRole(ref, context, ['admin', 'superadmin']);
}

/// Warden only guard
bool requireWarden(WidgetRef ref, BuildContext context) {
  return requireRole(ref, context, ['warden', 'admin', 'superadmin']);
}

/// Student only guard
bool requireStudent(WidgetRef ref, BuildContext context) {
  return requireRole(ref, context, ['student', 'warden', 'admin', 'superadmin']);
}

