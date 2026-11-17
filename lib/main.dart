import 'package:flutter/material.dart';

import 'data/catalog.dart';
import 'screens/home_screen.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await catalog.load();
  try {
    await appState.load();
  } catch (_) {
    runApp(const MaterialApp(
        home: Scaffold(
            body: SafeArea(
                child: Center(
      child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
              'Kayıtlı veriler okunamadı. Verilerini korumak için üzerine yazılmadı. '
              'Uygulama verilerini silmeden yedeğini kontrol et veya destek al.')),
    )))));
    return;
  }
  runApp(const PlanlamaApp());
}

class PlanlamaApp extends StatelessWidget {
  const PlanlamaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5));

    return MaterialApp(
      title: 'E-Kampüs',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        appBarTheme: AppBarTheme(
          centerTitle: true,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: scheme.onPrimary,
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
