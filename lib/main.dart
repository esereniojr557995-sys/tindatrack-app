import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:tindatrack/firebase_options.dart';
import 'package:tindatrack/screens/auth_pages.dart';
import 'package:tindatrack/screens/home_page.dart';
import 'package:tindatrack/screens/profile_setup_page.dart';
import 'package:tindatrack/services/auth.dart';
import 'package:tindatrack/services/backup.dart';
import 'package:tindatrack/services/settings.dart';
import 'package:tindatrack/utils/format.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await settings.init();
  await auth.init(); // waits for Firebase to say who is signed in
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // If the app stays open across midnight, make that day's automatic backup.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) Backup.autoSnapshot();
  }

  ThemeData _theme(Brightness b) {
    // Deep money-green. Change this one color to re-theme the whole app.
    final base = ColorScheme.fromSeed(seedColor: const Color(0xFF0B6E4F), brightness: b);
    final dark = b == Brightness.dark;
    // Soft green-tinted backgrounds instead of plain white/black.
    final cs = base.copyWith(
      surface: dark ? const Color(0xFF0E1814) : const Color(0xFFF0F7F3),
      surfaceContainerLow: dark ? const Color(0xFF15241E) : Colors.white,
      surfaceContainerHigh: dark ? const Color(0xFF1B2D26) : Colors.white,
      surfaceContainerHighest: dark ? const Color(0xFF22372F) : const Color(0xFFDDEBE3),
    );
    final round14 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    return ThemeData(
      colorScheme: cs,
      useMaterial3: true,
      scaffoldBackgroundColor: cs.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: cs.onSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cs.surfaceContainerLow,
        indicatorColor: cs.primaryContainer,
        labelTextStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: marigold,
        foregroundColor: heroGreen,
        extendedTextStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            shape: round14,
            minimumSize: const Size(0, 46),
            textStyle: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            shape: round14,
            minimumSize: const Size(0, 46),
            textStyle: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: cs.outline.withValues(alpha: 0.6))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: cs.outline.withValues(alpha: 0.6))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: cs.primary, width: 2)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([auth, settings]),
      builder: (_, _) => MaterialApp(
        navigatorKey: navKey,
        title: 'Tindatrack',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: settings.themeMode,
        home: !auth.signedIn
            ? const AuthPage()
            : !settings.profileComplete
                ? const ProfileSetupPage()
                : const HomePage(),
      ),
    );
  }
}