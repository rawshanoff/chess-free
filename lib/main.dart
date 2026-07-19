import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'models/game_model.dart';
import 'screens/splash_screen.dart';
import 'services/achievement_service.dart';
import 'services/elo_service.dart';
import 'services/settings_service.dart';
import 'services/sound_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final settings = SettingsService();
  await settings.init();
  await EloService().init();
  await AchievementService().loadAll();
  SoundService().enabled = settings.soundEnabled;
  // Restore saved sound theme
  final savedTheme = SoundTheme.values.firstWhere(
    (t) => t.label == settings.soundThemeName,
    orElse: () => SoundTheme.classic,
  );
  SoundService().setTheme(savedTheme);

  runApp(
    ChangeNotifierProvider(
      create: (_) => GameModel(),
      child: const ChessFreeApp(),
    ),
  );
}

class ChessFreeApp extends StatelessWidget {
  const ChessFreeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chess Free',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4CAF50),
          secondary: Color(0xFFFFC107),
          surface: Color(0xFF16213E),
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}
