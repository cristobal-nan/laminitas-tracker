import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/main_navigation_screen.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

void main() async {
  // Ensure Flutter engine is initialized before Hive
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive Local Database
  await StorageService.init();
  
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Album Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainNavigationScreen(),
    );
  }
}
