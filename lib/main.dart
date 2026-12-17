import 'package:flutter/material.dart';
import 'core/models/clinical_models.dart';
import 'core/services/session_scope.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EarCareApp());
}

class EarCareApp extends StatefulWidget {
  const EarCareApp({super.key});

  @override
  State<EarCareApp> createState() => _EarCareAppState();
}

class _EarCareAppState extends State<EarCareApp> {
  final ClinicalSession _session = ClinicalSession();

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: _session,
      child: MaterialApp(
        title: 'EarCare Clinical',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.buildTheme(),
        home: const HomeScreen(),
      ),
    );
  }
}
