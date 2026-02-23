import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/incident_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/incident_card.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/loader.dart';

class AlertsListScreen extends ConsumerWidget {
  const AlertsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    if (user?.collegeId == null) {
      return const Scaffold(
        body: Center(child: Text('College ID not found')),
      );
    }

    final incidentsAsync = ref.watch(
      incidentsProvider({
        'collegeId': user!.collegeId!,
        'limit': 100,
      }),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts'),
      ),
      body: incidentsAsync.when(
        data: (incidents) {
          // Sort by severity and time
          incidents.sort((a, b) {
            final severityOrder = {'critical': 4, 'high': 3, 'medium': 2, 'low': 1};
            final aSeverity = severityOrder[a.severity.toLowerCase()] ?? 0;
            final bSeverity = severityOrder[b.severity.toLowerCase()] ?? 0;
            if (aSeverity != bSeverity) {
              return bSeverity.compareTo(aSeverity);
            }
            return b.createdAt.compareTo(a.createdAt);
          });

          if (incidents.isEmpty) {
            return const Center(child: Text('No alerts'));
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(incidentsProvider({
                'collegeId': user.collegeId!,
                'limit': 100,
              }));
            },
            child: ListView.builder(
              itemCount: incidents.length,
              itemBuilder: (context, index) {
                final incident = incidents[index];
                return IncidentCard(
                  incident: incident,
                  onTap: () {
                    context.push('/warden/incident/${incident.id}');
                  },
                );
              },
            ),
          );
        },
        loading: () => const AppLoader(),
        error: (error, stack) => Center(
          child: Text('Error: $error'),
        ),
      ),
    );
  }
}

