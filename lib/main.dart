import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'utils/constants.dart';
import 'providers/theme_provider.dart';
import 'providers/font_provider.dart';
import 'providers/favorites_provider.dart';
import 'services/preferences_service.dart';
import 'services/favorites_service.dart';
import 'services/database_service.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Desktop platforms (Windows, Linux, macOS) need sqflite_common_ffi.
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  final prefsService = PreferencesService();
  await prefsService.init();

  // Kick off DB init in the background so it doesn't block runApp().
  // The UI shows a loading state while the database is prepared.
  final dbFuture = DatabaseService().database;

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: prefsService),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(prefsService)..loadTheme(),
        ),
        ChangeNotifierProvider(
          create: (_) => FontProvider(prefsService)..loadFont(),
        ),
        ChangeNotifierProvider(
          create: (_) => FavoritesProvider(FavoritesService())..loadFavorites(),
        ),
        ChangeNotifierProvider(create: (_) => DbReadyProvider(dbFuture)),
      ],
      child: const PrayerApp(),
    ),
  );
}

/// Tracks whether the database has finished initialising.
///
/// Created with a [Future] so the UI can display a loading indicator while
/// the database is prepared, then switch to the real content — even for
/// a first-install seed-data sync that takes several seconds.
class DbReadyProvider extends ChangeNotifier {
  DbReadyProvider(Future<void> dbFuture) {
    dbFuture
        .then((_) {
          _ready = true;
          _error = null;
          notifyListeners();
        })
        .catchError((error) {
          _ready = true;
          _error = error;
          notifyListeners();
        });
  }

  bool _ready = false;
  Object? _error;

  bool get isReady => _ready;
  Object? get error => _error;
}

class PrayerApp extends StatelessWidget {
  const PrayerApp({super.key});

  static const _seedColor = AppColors.seed;
  static final _lightTheme = _buildTheme(Brightness.light);
  static final _darkTheme = _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Noto Sans',
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: brightness == Brightness.dark ? Clip.antiAlias : null,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: brightness,
        tertiary: brightness == Brightness.dark ? AppColors.accent : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeProvider>().themeMode;

    return MaterialApp(
      title: 'Prayers',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      home: const _AppGate(),
    );
  }
}

/// Waits for the database to be ready before showing the home screen.
///
/// This prevents the blank-screen hang: the UI appears instantly with a
/// loading indicator, and the home screen shows once [DbReadyProvider] marks
/// the database as initialised.
class _AppGate extends StatelessWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context) {
    final dbState = context.watch<DbReadyProvider>();

    if (!dbState.isReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (dbState.error != null) {
      return const _DbErrorScreen();
    }

    return const HomeScreen();
  }
}

/// Shown when the database failed to initialise (disk full, permissions, etc.).
class _DbErrorScreen extends StatelessWidget {
  const _DbErrorScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 72,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 24),
              Text(
                'Database Error',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Could not open the prayer database.\n'
                'Please check available disk space and restart the app.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
