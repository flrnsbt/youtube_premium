import 'package:audio_session/audio_session.dart';
import 'package:material_ui/material_ui.dart';

import 'ui/youtube_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final audioSession = await AudioSession.instance;
  await audioSession.configure(const AudioSessionConfiguration.music());
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool? _youtubeIsDark;

  void _updateTheme(bool isDark) {
    if (_youtubeIsDark == isDark) return;
    setState(() => _youtubeIsDark = isDark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YouTube Premium',
      debugShowCheckedModeBanner: false,
      theme: _themeFor(Brightness.light),
      darkTheme: _themeFor(Brightness.dark),
      themeMode: switch (_youtubeIsDark) {
        null => ThemeMode.system,
        true => ThemeMode.dark,
        false => ThemeMode.light,
      },
      home: YoutubeScreen(onThemeChanged: _updateTheme),
    );
  }

  ThemeData _themeFor(Brightness brightness) {
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.red,
        brightness: brightness,
        surface: brightness == Brightness.light ? Colors.white : const Color(0xFF0F0F0F),
      ),
      brightness: brightness,
      useMaterial3: true,
    );
    return theme.copyWith(
      scaffoldBackgroundColor: theme.colorScheme.surface
    );
  }
}
