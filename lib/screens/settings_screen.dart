import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../providers/font_provider.dart';
import '../providers/theme_provider.dart';
import '../services/preferences_service.dart';
import '../utils/constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _fontFamilies = ['', 'serif', 'monospace', 'Noto Sans'];

  static const _fontLabels = {
    '': 'System Default',
    'serif': 'Serif',
    'monospace': 'Monospace',
    'Noto Sans': 'Noto Sans',
  };

  late bool _keepScreenOn;
  late PreferencesService _prefs;

  @override
  void initState() {
    super.initState();
    _prefs = context.read<PreferencesService>();
    _keepScreenOn = _prefs.getKeepScreenOn();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeProvider = context.watch<ThemeProvider>();
    final fontProvider = context.watch<FontProvider>();
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // ── Theme Section ──
          _SectionCard(
            icon: Icons.palette_outlined,
            title: 'Theme',
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: ThemeMode.values.map((mode) {
                  final selected = themeProvider.themeMode == mode;
                  final label = _themeLabel(mode);
                  final icon = _themeIcon(mode);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Material(
                        borderRadius: BorderRadius.circular(16),
                        color: selected
                            ? colorScheme.primaryContainer
                            : colorScheme.surfaceContainerHighest.withValues(
                                alpha: 0.5,
                              ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => themeProvider.setThemeMode(mode),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                              horizontal: 8,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  icon,
                                  size: 26,
                                  color: selected
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: selected
                                        ? colorScheme.onPrimaryContainer
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Font Family Section ──
          _SectionCard(
            icon: Icons.font_download_outlined,
            title: 'Font Family',
            child: DropdownButtonFormField<String>(
              initialValue: fontProvider.fontFamily,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: colorScheme.outline.withValues(alpha: 0.5),
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                filled: true,
                fillColor: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
              ),
              items: _fontFamilies.map((family) {
                return DropdownMenuItem(
                  value: family,
                  child: Text(
                    _fontLabels[family]!,
                    style: TextStyle(
                      fontFamily: family.isEmpty ? null : family,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) fontProvider.setFontFamily(value);
              },
            ),
          ),

          const SizedBox(height: 16),

          // ── Font Size Section ──
          _SectionCard(
            icon: Icons.text_fields,
            title: 'Font Size',
            subtitle: '${fontProvider.fontSize.round()}',
            trailing: IconButton(
              icon: const Icon(Icons.restart_alt, size: 20),
              tooltip: 'Reset to default',
              onPressed: () => fontProvider.setFontSize(16),
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.format_size,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderThemeData(
                        activeTrackColor: AppColors.accent,
                        thumbColor: AppColors.accent,
                        inactiveTrackColor: colorScheme.surfaceContainerHighest,
                        overlayColor: AppColors.accent.withValues(alpha: 0.12),
                        activeTickMarkColor: Colors.transparent,
                        inactiveTickMarkColor: Colors.transparent,
                      ),
                      child: Slider(
                        value: fontProvider.fontSize.clamp(16.0, 36.0),
                        min: 16,
                        max: 36,
                        divisions: 10,
                        label: '${fontProvider.fontSize.round()}',
                        onChanged: (value) => fontProvider.setFontSize(value),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${fontProvider.fontSize.round()}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ── Keep Screen On Section ──
          _SectionCard(
            icon: Icons.screen_lock_portrait,
            title: 'Screen',
            child: Column(
              children: [
                SwitchListTile(
                  value: _keepScreenOn,
                  onChanged: (value) async {
                    setState(() => _keepScreenOn = value);
                    await _prefs.setKeepScreenOn(_keepScreenOn);
                    if (_keepScreenOn) {
                      await WakelockPlus.enable();
                    } else {
                      await WakelockPlus.disable();
                    }
                  },
                  title: const Text(
                    'Keep screen on',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Prevent the screen from turning off while reading',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.brightness_medium_outlined,
                      color: colorScheme.onPrimaryContainer,
                      size: 22,
                    ),
                  ),
                  contentPadding: const EdgeInsets.only(left: 4, right: 8),
                  activeThumbColor: AppColors.accent,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── Preview ──
          Text(
            'Preview',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _prefs.getLanguage() == 'Dangme'
                    ? 'I ngɛ Mo pɛɛ kpae kɛ ha O tɔmi kɛ kemi, O ye Nyautsɛ, '
                          'nɛ i ngɛ O mɔbɔ nami bae ngɛ blɔ nɔ nɛ O suɔ nɛ O '
                          'sɔmɔlihi a gu kɛ ba O ngɔ.'
                    : 'O Awurade! Wo ne me guankɔbea, na mede me koma ato hɔ '
                          'rehwɛ Wo nsenkyerɛnne kwan.',
                style: TextStyle(
                  fontFamily: fontProvider.fontFamily.isEmpty
                      ? null
                      : fontProvider.fontFamily,
                  fontSize: fontProvider.fontSize,
                  height: 1.7,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System';
    }
  }

  IconData _themeIcon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode;
      case ThemeMode.dark:
        return Icons.dark_mode;
      case ThemeMode.system:
        return Icons.settings_brightness;
    }
  }
}

/// A reusable section card that wraps settings groups with a header.
class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
