import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

/// Wraps SharedPreferences for persisting user settings.
class PreferencesService {
  static const _keyThemeMode = 'theme_mode';
  static const _keyFontFamily = 'font_family';
  static const _keyFontSize = 'font_size';
  static const _keyLanguage = 'selected_language';
  static const _keyKeepScreenOn = 'keep_screen_on';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Theme ──

  ThemeMode getThemeMode() {
    final index = (_prefs.getInt(_keyThemeMode) ?? 0).clamp(
      0,
      ThemeMode.values.length - 1,
    );
    return ThemeMode.values[index];
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setInt(_keyThemeMode, mode.index);
  }

  // ── Font Family ──

  String getFontFamily() {
    return _prefs.getString(_keyFontFamily) ?? '';
  }

  Future<void> setFontFamily(String family) async {
    await _prefs.setString(_keyFontFamily, family);
  }

  // ── Font Size ──

  double getFontSize() {
    return _prefs.getDouble(_keyFontSize) ?? 16.0;
  }

  Future<void> setFontSize(double size) async {
    await _prefs.setDouble(_keyFontSize, size);
  }

  // ── Language ──

  String? getLanguage() {
    return _prefs.getString(_keyLanguage);
  }

  Future<void> setLanguage(String language) async {
    await _prefs.setString(_keyLanguage, language);
  }

  // ── Keep Screen On ──

  bool getKeepScreenOn() {
    return _prefs.getBool(_keyKeepScreenOn) ?? false;
  }

  Future<void> setKeepScreenOn(bool value) async {
    await _prefs.setBool(_keyKeepScreenOn, value);
  }
}
