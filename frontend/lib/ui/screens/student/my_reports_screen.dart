import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/incident_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/incident_card.dart';
import '../../widgets/loader.dart';
import 'incident_detail_screen.dart';

class MyReportsScreen extends ConsumerWidget {
  const MyReportsScreen({super.key});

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
        title: const Text('My Reports'),
      ),
      body: incidentsAsync.when(
        data: (incidents) {
          // Filter to only show user's reports
          final myIncidents = incidents.where(
            (incident) => incident.reporterId == user.id,
          ).toList();

          if (myIncidents.isEmpty) {
            return const Center(
              child: Text('No reports yet'),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(incidentsProvider({
                'collegeId': user.collegeId!,
                'limit': 100,
              }));
            },
            child: ListView.builder(
              itemCount: myIncidents.length,
              itemBuilder: (context, index) {
                final incident = myIncidents[index];
                return IncidentCard(
                  incident: incident,
                  onTap: () {
                    context.push('/student/incident/${incident.id}');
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

