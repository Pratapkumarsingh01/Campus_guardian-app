import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'providers/auth_provider.dart';

// Auth Screens
import 'ui/screens/auth/login_screen.dart';
import 'ui/screens/auth/register_screen.dart';
import 'ui/screens/splash_screen.dart';
import 'ui/screens/profile_screen.dart';
import 'ui/screens/settings_screen.dart';

// Student screens
import 'ui/screens/student/student_dashboard_screen.dart';
import 'ui/screens/student/report_incident_screen.dart';
import 'ui/screens/student/safety_companion_screen.dart';
import 'ui/screens/student/heatmap_screen.dart';
import 'ui/screens/student/my_reports_screen.dart';
import 'ui/screens/student/alerts_feed_screen.dart';
import 'ui/screens/student/incident_detail_screen.dart';

// Warden screens
import 'ui/screens/warden/warden_dashboard_screen.dart';
import 'ui/screens/warden/alerts_list_screen.dart';
import 'ui/screens/warden/incident_detail_screen.dart';
import 'ui/screens/warden/map_screen.dart';
import 'ui/screens/warden/patrol_system_screen.dart';
import 'ui/screens/warden/shifts_screen.dart';

// Admin screens
import 'ui/screens/admin/admin_dashboard_screen.dart';
import 'ui/screens/admin/user_approvals_screen.dart';
import 'ui/screens/admin/cctv_management_screen.dart';
import 'ui/screens/admin/incidents_screen.dart';
import 'ui/screens/admin/broadcast_screen.dart';
import 'ui/screens/admin/heatmap_prediction_screen.dart';
import 'ui/screens/admin/analytics_dashboard_screen.dart';

// SuperAdmin screens
import 'ui/screens/superadmin/superadmin_dashboard_screen.dart';
import 'ui/screens/superadmin/college_approval_screen.dart';
import 'ui/screens/superadmin/college_management_screen.dart';
import 'ui/screens/superadmin/model_manager_screen.dart';
import 'ui/screens/superadmin/system_monitoring_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: false,

    redirect: (context, state) {
      final user = authState.user;
      final isLoggedIn = authState.isAuthenticated;

      final loc = state.matchedLocation;
      final isAuthPage = loc == '/login' || loc == '/register' || loc == '/splash';

      // -----------------------------
      // NOT LOGGED IN → send to login
      // -----------------------------
      if (!isLoggedIn && !isAuthPage) {
        return '/login';
      }

      // -----------------------------
      // LOGGED IN → prevent access to login/register
      // -----------------------------
      if (isLoggedIn && isAuthPage) {
        return _routeForRole(user!.role);
      }

      // -----------------------------
      // ROLE PROTECTION (offline safe)
      // -----------------------------
      if (isLoggedIn && user != null) {
        final role = user.role;

        // Student section
        if (loc.startsWith('/student/') &&
            !_allowedFor(role, ['student', 'warden', 'admin', 'superadmin'])) {
          return _routeForRole(role);
        }

        // Warden section
        if (loc.startsWith('/warden/') &&
            !_allowedFor(role, ['warden', 'admin', 'superadmin'])) {
          return _routeForRole(role);
        }

        // Admin section
        if (loc.startsWith('/admin/') &&
            !_allowedFor(role, ['admin', 'superadmin'])) {
          return _routeForRole(role);
        }

        // Superadmin section
        if (loc.startsWith('/superadmin/') && role != 'superadmin') {
          return _routeForRole(role);
        }
      }

      return null;
    },

    // 🔥 ALL ROUTES BELOW
    routes: [

      // ---- Core screens ----
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),

      // ---- Student ----
      GoRoute(path: '/student/dashboard', builder: (_, __) => const StudentDashboardScreen()),
      GoRoute(path: '/student/report-incident', builder: (_, __) => const ReportIncidentScreen()),
      GoRoute(path: '/student/safety-companion', builder: (_, __) => const SafetyCompanionScreen()),
      GoRoute(path: '/student/heatmap', builder: (_, __) => const HeatmapScreen()),
      GoRoute(path: '/student/my-reports', builder: (_, __) => const MyReportsScreen()),
      GoRoute(path: '/student/alerts', builder: (_, __) => const AlertsFeedScreen()),
      GoRoute(
        path: '/student/incident/:id',
        builder: (_, state) => IncidentDetailScreen(
          incidentId: state.pathParameters['id']!,
        ),
      ),

      // ---- Warden ----
      GoRoute(path: '/warden/dashboard', builder: (_, __) => const WardenDashboardScreen()),
      GoRoute(path: '/warden/alerts', builder: (_, __) => const AlertsListScreen()),
      GoRoute(
        path: '/warden/incident/:id',
        builder: (_, state) => WardenIncidentDetailScreen(
          incidentId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(path: '/warden/map', builder: (_, __) => const MapScreen()),
      GoRoute(path: '/warden/patrol', builder: (_, __) => const PatrolSystemScreen()),
      GoRoute(path: '/warden/shifts', builder: (_, __) => const ShiftsScreen()),

      // ---- Admin ----
      GoRoute(path: '/admin/dashboard', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/user-approvals', builder: (_, __) => const UserApprovalsScreen()),
      GoRoute(path: '/admin/cctv', builder: (_, __) => const CCTVManagementScreen()),
      GoRoute(path: '/admin/incidents', builder: (_, __) => const AdminIncidentsScreen()),
      GoRoute(path: '/admin/broadcast', builder: (_, __) => const BroadcastScreen()),
      GoRoute(path: '/admin/heatmap-prediction', builder: (_, __) => const HeatmapPredictionScreen()),
      GoRoute(path: '/admin/analytics', builder: (_, __) => const AnalyticsDashboardScreen()),

      // ---- SuperAdmin ----
      GoRoute(path: '/superadmin/dashboard', builder: (_, __) => const SuperAdminDashboardScreen()),
      GoRoute(path: '/superadmin/college-approval', builder: (_, __) => const CollegeApprovalScreen()),
      GoRoute(path: '/superadmin/colleges', builder: (_, __) => const CollegeManagementScreen()),
      GoRoute(path: '/superadmin/model-manager', builder: (_, __) => const ModelManagerScreen()),
      GoRoute(path: '/superadmin/monitoring', builder: (_, __) => const SystemMonitoringScreen()),
    ],
  );
});


// -------------------
// Helper Functions
// -------------------

bool _allowedFor(String role, List<String> allowed) => allowed.contains(role);

String _routeForRole(String role) {
  switch (role) {
    case 'superadmin':
      return '/superadmin/dashboard';
    case 'admin':
      return '/admin/dashboard';
    case 'warden':
      return '/warden/dashboard';
    case 'student':
      return '/student/dashboard';
    default:
      return '/login';
  }
}
