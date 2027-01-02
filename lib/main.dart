import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'models/theme_model.dart';
import 'screens/home_shell.dart';
import 'services/app_state.dart';
import 'services/audio_handler.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final storage = StorageService();
  try {
    await storage.init();
  } catch (_) {}

  // Proper persistent MediaSession config for Android 15 & Realme Mini Capsule.
  VexatuneAudioHandler audioHandler;
  try {
    audioHandler = await AudioService.init<VexatuneAudioHandler>(
      builder: () => VexatuneAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.vexatune.music.channel.audio',
        androidNotificationChannelName: 'Vexatune Playback',
        androidNotificationChannelDescription:
            'Persistent controls for background music playback',
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: false,
        androidNotificationIcon: 'drawable/ic_stat_music_note',
        androidShowNotificationBadge: false,
        preloadArtwork: true,
      ),
    ).timeout(const Duration(seconds: 10));
  } catch (_) {
    audioHandler = VexatuneAudioHandler();
  }

  final appState = AppState(
    storage: storage,
    audioHandler: audioHandler,
  );
  // Instant synchronous load of theme + cached library before first frame.
  appState.loadSavedPreferences();

  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: const VexatuneApp(),
    ),
  );

  // Restore last queue/track/position & only auto-scan if cache is empty.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(appState.initializeAsync());
  });
}

class VexatuneApp extends StatelessWidget {
  const VexatuneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<AppState, (ThemeSettings, Color?)>(
      selector: (_, state) => (state.themeSettings, state.adaptiveAccentColor),
      builder: (context, data, _) {
        final settings = data.$1;
        final adaptiveAccent = data.$2;
        final effectiveAccent =
            (settings.adaptiveAlbumColor && adaptiveAccent != null)
                ? adaptiveAccent
                : settings.accentColor;

        final isLight = settings.primaryColor.computeLuminance() > 0.55;
        final brightness = isLight ? Brightness.light : Brightness.dark;
        final onPrimarySurface = isLight ? const Color(0xFF121318) : Colors.white;
        final onAccent = effectiveAccent.computeLuminance() > 0.5
            ? const Color(0xFF101014)
            : Colors.white;

        final colorScheme = ColorScheme(
          brightness: brightness,
          primary: effectiveAccent,
          onPrimary: onAccent,
          secondary: effectiveAccent.withOpacity(0.82),
          onSecondary: onAccent,
          error: const Color(0xFFEF4444),
          onError: Colors.white,
          surface: settings.primaryColor,
          onSurface: onPrimarySurface,
        );

        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                isLight ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness:
                isLight ? Brightness.dark : Brightness.light,
          ),
        );

        return MaterialApp(
          title: 'Vexatune',
          debugShowCheckedModeBanner: false,
          themeMode: isLight ? ThemeMode.light : ThemeMode.dark,
          theme: ThemeData(
            useMaterial3: true,
            brightness: brightness,
            colorScheme: colorScheme,
            scaffoldBackgroundColor: settings.primaryColor,
            splashFactory: InkSparkle.splashFactory,
            textTheme: ThemeData(brightness: brightness).textTheme.apply(
                  bodyColor: onPrimarySurface,
                  displayColor: onPrimarySurface,
                ),
            appBarTheme: AppBarTheme(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              foregroundColor: onPrimarySurface,
            ),
            sliderTheme: SliderThemeData(
              activeTrackColor: effectiveAccent,
              thumbColor: effectiveAccent,
              inactiveTrackColor: onPrimarySurface.withOpacity(0.18),
              overlayColor: effectiveAccent.withOpacity(0.16),
              trackHeight: 3.5,
            ),
          ),
          home: const HomeShell(),
        );
      },
    );
  }
}
