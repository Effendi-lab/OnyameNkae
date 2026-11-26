import 'package:material_ui/material_ui.dart';
import '../services/preferences_service.dart';

/// Provides the current font family and size, persisting changes.
class FontProvider extends ChangeNotifier {
  final PreferencesService _prefs;
  String _fontFamily = '';
  double _fontSize = 16.0;

  String get fontFamily => _fontFamily;
  double get fontSize => _fontSize;

  FontProvider(this._prefs);

  /// The set of font families that the app currently supports.
  static const _knownFamilies = {'serif', 'monospace', 'Noto Sans'};

  /// Load persisted font settings.
  Future<void> loadFont() async {
    final saved = _prefs.getFontFamily();
    // Reset to Noto Sans if the saved family is no longer available.
    _fontFamily = _knownFamilies.contains(saved) ? saved : 'Noto Sans';
    _fontSize = _prefs.getFontSize().clamp(16.0, 36.0);
    notifyListeners();
  }

  /// Set and persist font family.
  Future<void> setFontFamily(String family) async {
    _fontFamily = family;
    await _prefs.setFontFamily(family);
    notifyListeners();
  }

  /// Set and persist font size.
  Future<void> setFontSize(double size) async {
    _fontSize = size.clamp(16.0, 36.0);
    await _prefs.setFontSize(_fontSize);
    notifyListeners();
  }
}
