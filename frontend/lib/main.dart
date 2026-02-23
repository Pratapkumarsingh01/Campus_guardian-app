import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation (optional)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    const ProviderScope(
      child: CampusGuardianXApp(),
    ),
  );
}

class CampusGuardianXApp extends ConsumerWidget {
  const CampusGuardianXApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Read the router
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Campus Guardian X',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
    );
  }
}
