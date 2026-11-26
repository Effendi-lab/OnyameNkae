import 'package:material_ui/material_ui.dart';
import '../services/preferences_service.dart';

/// Provides the current theme mode and persists changes.
class ThemeProvider extends ChangeNotifier {
  final PreferencesService _prefs;
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  ThemeProvider(this._prefs);

  /// Load the persisted theme mode.
  Future<void> loadTheme() async {
    _themeMode = _prefs.getThemeMode();
    notifyListeners();
  }

  /// Set and persist a new theme mode.
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs.setThemeMode(mode);
    notifyListeners();
  }
}
