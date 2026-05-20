import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';

import 'screens/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://pmnjjghqrahmwekqqhez.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBtbmpqZ2hxcmFobXdla3FxaGV6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYxNzI4ODksImV4cCI6MjA5MTc0ODg4OX0.tF4f_tsdbWWeSCk8_93pN5Q2O0L7BqAdzgIM5USSkbM',
  );

  runApp(const TravelPlanningApp());
}

class TravelPlanningApp extends StatelessWidget {
  const TravelPlanningApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Check if user is already logged in
    final session = Supabase.instance.client.auth.currentSession;

    return MaterialApp(
      title: 'Travel Planning',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: session != null ? const MainScreen() : const LoginScreen(),
    );
  }
}
