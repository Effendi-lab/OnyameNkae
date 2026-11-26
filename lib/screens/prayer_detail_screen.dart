import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_drop_cap_text/flutter_drop_cap_text.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart' show SharePlus, ShareParams;

import '../models/prayer.dart';
import '../providers/favorites_provider.dart';
import '../providers/font_provider.dart';
import '../services/database_service.dart';
import '../services/timing_service.dart';
import '../utils/constants.dart';
import '../utils/markdown_utils.dart';

/// Thin wrapper screen for phone navigation. Exists so all existing callers
/// (home_screen.dart, search_screen.dart) continue to work unchanged.
/// The actual body logic lives in [PrayerDetailBody].
class PrayerDetailScreen extends StatelessWidget {
  final Prayer prayer;
  final bool showNavigation;
  final List<Prayer>? prayers;

  const PrayerDetailScreen({
    super.key,
    required this.prayer,
    this.showNavigation = true,
    this.prayers,
  });

  @override
  Widget build(BuildContext context) {
    // Scaffold is needed on phone so the route has a proper background color
    // for both light and dark mode.
    return Scaffold(
      body: PrayerDetailBody(
        prayer: prayer,
        showNavigation: showNavigation,
        prayers: prayers,
        onBack: () => Navigator.pop(context),
      ),
    );
  }
}

/// Reusable prayer reading body, usable both inside a Scaffold (phone) and
/// inside a split-view Row (tablet).
class PrayerDetailBody extends StatefulWidget {
  /// The prayer to display.
  final Prayer prayer;

  /// Whether to show prev/next navigation arrows. Typically true in a category
  /// context where multiple prayers exist, false for single-prayer display.
  final bool showNavigation;

  /// Called when the user taps the back arrow. When null the back button is
  /// hidden.
  final VoidCallback? onBack;

  /// Called after prev/next navigation changes the displayed prayer. Used by
  /// the tablet split-view to keep the left-pane selection in sync.
  final ValueChanged<Prayer>? onPrayerChanged;

  /// Optional pre-filtered prayer list for navigation scope. When provided,
  /// prev/next navigation stays within this list instead of loading all
  /// prayers by category.
  final List<Prayer>? prayers;

  const PrayerDetailBody({
    super.key,
    required this.prayer,
    this.showNavigation = true,
    this.onBack,
    this.onPrayerChanged,
    this.prayers,
  });

  @override
  State<PrayerDetailBody> createState() => _PrayerDetailBodyState();
}

class _PrayerDetailBodyState extends State<PrayerDetailBody>
    with WidgetsBindingObserver {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final DatabaseService _db = DatabaseService();
  bool _isPlaying = false;
  String? _audioPath;
  AudioTiming? _timing;
  int _highlightedSegment = -1;
  StreamSubscription? _positionSub;

  List<Prayer> _prayers = [];
  int _currentIndex = 0;

  Prayer get _currentPrayer =>
      _prayers.isNotEmpty ? _prayers[_currentIndex] : widget.prayer;
  bool get _hasPrev => _currentIndex > 0;
  bool get _hasNext => _currentIndex < _prayers.length - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audioPath = widget.prayer.audiopath;
    _loadCategoryPrayers();
    _initAudioPlayer();
    // _loadTiming(); // Re-enable when timing files are ready for all prayers
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Stop recitation when the app is sent to the background so audio does
    // not keep playing with the screen off.
    if (state == AppLifecycleState.paused && _isPlaying) {
      _stopAll();
    }
  }

  @override
  void didUpdateWidget(PrayerDetailBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only react to external prayer changes (e.g. tapping a different prayer
    // in the tablet list while a body is already alive). Skip when the change
    // originated from our own _navigateTo / onPrayerChanged cycle — the index
    // is already correct.
    if (widget.prayer.id != oldWidget.prayer.id &&
        (_prayers.isEmpty || widget.prayer.id != _currentPrayer.id)) {
      final newIndex = _prayers.indexWhere((p) => p.id == widget.prayer.id);
      if (newIndex >= 0) {
        _stopAll();
        setState(() {
          _currentIndex = newIndex;
          _audioPath = widget.prayer.audiopath;
        });
        // _loadTiming(); // Re-enable when timing files are ready
      } else {
        // Prayer not in the already-loaded list; reload the category.
        _loadCategoryPrayers();
      }
    }
  }

  Future<void> _loadCategoryPrayers() async {
    if (!widget.showNavigation) {
      _prayers = [widget.prayer];
      _currentIndex = 0;
      return;
    }
    // Use a pre-filtered list if provided (e.g. sub-group navigation).
    final source =
        widget.prayers ??
        await _db.getPrayersByCategory(widget.prayer.category);
    _prayers = source;
    _currentIndex = _prayers.indexWhere((p) => p.id == widget.prayer.id);
    if (_currentIndex < 0) _currentIndex = 0;
    if (mounted) setState(() {});
  }

  void _navigateTo(int index) {
    final prayer = _prayers[index];
    setState(() {
      _currentIndex = index;
      _audioPath = prayer.audiopath;
    });
    _stopAll();
    widget.onPrayerChanged?.call(prayer);
    // _loadTiming(); // Re-enable when timing files are ready
  }

  // Future<void> _loadTiming() async {
  //   final timing = await TimingService.loadTiming(_currentPrayer.audiopath);
  //   if (mounted) {
  //     setState(() => _timing = timing);
  //   }
  // }

  void _initAudioPlayer() {
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _highlightedSegment = -1;
        });
      }
    });

    // Audio highlight tracking — re-enable when timing files are ready.
    // _positionSub = _audioPlayer.onPositionChanged.listen(...)
  }

  Future<void> _stopAll() async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _highlightedSegment = -1;
      });
    }
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _stopAll();
      return;
    }

    if (_audioPath == null || _audioPath!.isEmpty) return;
    final rawPath = _audioPath!;

    try {
      // Asset-bundled audio (path starts with "assets/").
      if (rawPath.startsWith('assets/')) {
        // AssetSource expects the path relative to the assets/ directory.
        await _audioPlayer.play(
          AssetSource(rawPath.substring('assets/'.length)),
        );
        if (mounted) {
          setState(() {
            _isPlaying = true;
            _highlightedSegment = -1;
          });
        }
        return;
      }

      // Local file on disk — resolve relative paths against the app's
      // documents directory (e.g. "audios/…" for copy-once patterns).
      String path = rawPath;
      if (!p.isAbsolute(path)) {
        String dirPath;
        try {
          final dir = await getApplicationDocumentsDirectory();
          dirPath = dir.path;
        } catch (_) {
          dirPath = '.';
        }
        path = p.join(dirPath, path);
      }
      final file = File(path);
      if (await file.exists()) {
        await _audioPlayer.play(DeviceFileSource(path));
        if (mounted) {
          setState(() {
            _isPlaying = true;
            _highlightedSegment = -1;
          });
        }
      } else {
        _showAudioError();
      }
    } catch (_) {
      // Path resolution or playback failed — let the user know instead of
      // silently doing nothing.
      _showAudioError();
    }
  }

  /// Shows a subtle message when audio cannot be played, so a missing or
  /// unreadable file is not a silent no-op.
  void _showAudioError() {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Could not play this audio.')),
    );
  }

  void _sharePrayer() {
    final p = _currentPrayer;
    final buffer = StringBuffer()..writeln(stripMarkdown(p.title));
    if (p.number != null && p.number!.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('— ${p.number} —');
    }
    buffer
      ..writeln()
      ..writeln();
    if (p.prayerName != null && p.prayerName!.isNotEmpty) {
      buffer.writeln(stripMarkdown(p.prayerName!));
      buffer.writeln();
    }
    if (p.introduction != null && p.introduction!.isNotEmpty) {
      buffer.writeln(stripMarkdown(p.introduction!));
      buffer.writeln();
    }
    buffer.writeln(stripMarkdown(p.content));
    if (p.author != null && p.author!.isNotEmpty) {
      buffer.writeln();
      buffer.write('— ${p.author}');
    }
    final box = context.findRenderObject() as RenderBox?;
    SharePlus.instance.share(
      ShareParams(
        text: buffer.toString(),
        subject: stripMarkdown(p.title),
        // Required on iPad so the share sheet anchors to the widget instead of
        // crashing or appearing in the wrong place.
        sharePositionOrigin: box != null
            ? box.localToGlobal(Offset.zero) & box.size
            : null,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fontProvider = context.watch<FontProvider>();
    final favoritesProvider = context.watch<FavoritesProvider>();
    final isFav = favoritesProvider.isFavorite(_currentPrayer.id ?? -1);

    final actionIcons = _buildActionIcons(
      isFav: isFav,
      fontProvider: fontProvider,
      favoritesProvider: favoritesProvider,
    );

    final content = _buildContent(theme, fontProvider);

    // Single layout for both phone and tablet — action icons scroll with content.
    return SafeArea(
      top: true,
      bottom: false,
      child: CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, right: 8),
              child: Row(
                children: [
                  if (widget.onBack != null)
                    IconButton(
                      icon: Icon(Icons.arrow_back, color: AppColors.accent),
                      tooltip: 'Back',
                      onPressed: widget.onBack,
                    ),
                  const Spacer(),
                  ...actionIcons,
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: content),
        ],
      ),
    );
  }

  /// Builds the play, share, font, and favorite action icons.
  List<Widget> _buildActionIcons({
    required bool isFav,
    required FontProvider fontProvider,
    required FavoritesProvider favoritesProvider,
  }) {
    final hasAudio =
        _currentPrayer.audiopath != null &&
        _currentPrayer.audiopath!.isNotEmpty;

    return [
      if (hasAudio)
        IconButton(
          icon: Icon(
            _isPlaying ? Icons.stop_circle : Icons.play_circle_fill,
            size: 30,
            color: AppColors.accent,
          ),
          tooltip: _isPlaying ? 'Stop' : 'Play prayer',
          onPressed: _togglePlay,
        ),
      IconButton(
        icon: const Icon(Icons.share, color: AppColors.accent),
        tooltip: 'Share prayer',
        onPressed: _sharePrayer,
      ),
      IconButton(
        icon: const Icon(Icons.text_fields, color: AppColors.accent),
        tooltip: 'Font settings',
        onPressed: () => _showFontSheet(context, fontProvider),
      ),
      IconButton(
        icon: Icon(
          isFav ? Icons.favorite : Icons.favorite_border,
          color: AppColors.accent,
        ),
        tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
        onPressed: () {
          favoritesProvider.toggleFavorite(_currentPrayer.id ?? -1);
        },
      ),
    ];
  }

  /// Builds the main body content: category heading, navigation, prayer text.
  Widget _buildContent(ThemeData theme, FontProvider fontProvider) {
    final effectiveFontFamily = fontProvider.fontFamily.isEmpty
        ? null
        : fontProvider.fontFamily;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category as headline (with navigation arrows when enabled)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: widget.showNavigation
                ? Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: _hasPrev
                            ? IconButton(
                                icon: Icon(
                                  Icons.chevron_left,
                                  color: AppColors.accent,
                                  size: 28,
                                ),
                                tooltip: 'Previous prayer',
                                onPressed: () => _navigateTo(_currentIndex - 1),
                              )
                            : null,
                      ),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _currentPrayer.category,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: _hasNext
                            ? IconButton(
                                icon: Icon(
                                  Icons.chevron_right,
                                  color: AppColors.accent,
                                  size: 28,
                                ),
                                tooltip: 'Next prayer',
                                onPressed: () => _navigateTo(_currentIndex + 1),
                              )
                            : null,
                      ),
                    ],
                  )
                : Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _currentPrayer.category,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 16),

          // Prayer content with drop cap (introduction inside the card)
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Prayer name (if any) — centered above the introduction.
                  if (_currentPrayer.prayerName != null &&
                      _currentPrayer.prayerName!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Center(
                        child: Text(
                          _currentPrayer.prayerName!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: effectiveFontFamily,
                            fontSize: fontProvider.fontSize,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  // Introduction (if any) — inside the card.
                  // Supports **bold** and __italic__ inline markers.
                  if (_currentPrayer.introduction != null &&
                      _currentPrayer.introduction!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: RichText(
                        text: parseInlineMarkdown(
                          _currentPrayer.introduction!,
                          baseStyle: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: effectiveFontFamily,
                            fontSize: fontProvider.fontSize - 2,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  // Instruction (if any) — inside the card, between intro and content.
                  // Supports **bold** and __italic__ inline markers.
                  if (_currentPrayer.instruction != null &&
                      _currentPrayer.instruction!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: RichText(
                        text: parseInlineMarkdown(
                          _currentPrayer.instruction!,
                          baseStyle: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: effectiveFontFamily,
                            fontSize: fontProvider.fontSize - 2,
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                  // Verse number (if any) — shown above content for hidden words.
                  if (_currentPrayer.number != null &&
                      _currentPrayer.number!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: Center(
                          child: Text(
                            '— ${_currentPrayer.number} —',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontFamily: effectiveFontFamily,
                              fontSize: fontProvider.fontSize,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_currentPrayer.content.isNotEmpty)
                    _buildContentWidget(
                      theme,
                      fontProvider,
                      effectiveFontFamily,
                    ),
                  if (_currentPrayer.author != null &&
                      _currentPrayer.author!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        _currentPrayer.author!,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: fontProvider.fontSize - 4,
                          fontFamily: effectiveFontFamily,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  /// Builds the prayer content with optional audio segment highlighting.
  Widget _buildContentWidget(
    ThemeData theme,
    FontProvider fontProvider,
    String? effectiveFontFamily,
  ) {
    final showHighlighting = _timing != null && _isPlaying;

    if (!showHighlighting) {
      if (_currentPrayer.dropcap) {
        return DropCapText(
          _currentPrayer.content,
          dropCapChars: 1,
          forceNoDescent: true,
          mode: DropCapMode.inside,
          parseInlineMarkdown: true,
          dropCapPadding: const EdgeInsets.only(top: 3, right: 8),
          style: theme.textTheme.bodyLarge?.copyWith(
            fontFamily: effectiveFontFamily,
            fontSize: fontProvider.fontSize,
            height: 1.5,
            letterSpacing: 0.2,
          ),
          dropCapStyle: TextStyle(
            fontSize: fontProvider.fontSize * 2.8,
            fontWeight: FontWeight.normal,
            color: theme.textTheme.bodyLarge?.color,
            fontFamily: effectiveFontFamily,
            height: 1.0,
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: RichText(
          text: parseInlineMarkdown(
            _currentPrayer.content,
            baseStyle: theme.textTheme.bodyLarge?.copyWith(
              fontFamily: effectiveFontFamily,
              fontSize: fontProvider.fontSize,
              height: 1.7,
              letterSpacing: 0.2,
            ),
          ),
        ),
      );
    }

    final baseStyle = theme.textTheme.bodyLarge?.copyWith(
      fontFamily: effectiveFontFamily,
      fontSize: fontProvider.fontSize,
      height: 1.7,
      letterSpacing: 0.2,
    );
    if (baseStyle == null) {
      return const SizedBox.shrink();
    }

    final spans = <InlineSpan>[];
    final highlightOpacity = theme.brightness == Brightness.dark ? 0.25 : 0.1;

    for (int i = 0; i < _timing!.segments.length; i++) {
      final seg = _timing!.segments[i];
      final isActive = i == _highlightedSegment;
      final trailing = (i < _timing!.segments.length - 1) ? ' ' : '';

      if (isActive) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: highlightOpacity),
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text('${seg.text}$trailing', style: baseStyle),
            ),
          ),
        );
      } else {
        spans.add(TextSpan(text: '${seg.text}$trailing', style: baseStyle));
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: RichText(text: TextSpan(children: spans)),
    );
  }

  void _showFontSheet(BuildContext context, FontProvider fontProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FontSettingsSheet(fontProvider: fontProvider),
    );
  }
}

/// Bottom sheet content for adjusting font family and size.
class _FontSettingsSheet extends StatefulWidget {
  final FontProvider fontProvider;
  const _FontSettingsSheet({required this.fontProvider});

  @override
  State<_FontSettingsSheet> createState() => _FontSettingsSheetState();
}

class _FontSettingsSheetState extends State<_FontSettingsSheet> {
  late double _fontSize;
  late String _fontFamily;

  @override
  void initState() {
    super.initState();
    _fontSize = widget.fontProvider.fontSize;
    _fontFamily = widget.fontProvider.fontFamily;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Icon(
                Icons.text_fields,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Font Settings',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Text('Font Family', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _FontChip(
                label: 'Serif',
                family: 'serif',
                selected: _fontFamily == 'serif',
                onTap: () {
                  setState(() => _fontFamily = 'serif');
                  widget.fontProvider.setFontFamily('serif');
                },
              ),
              _FontChip(
                label: 'Monospace',
                family: 'monospace',
                selected: _fontFamily == 'monospace',
                onTap: () {
                  setState(() => _fontFamily = 'monospace');
                  widget.fontProvider.setFontFamily('monospace');
                },
              ),
              _FontChip(
                label: 'Noto Sans',
                family: 'Noto Sans',
                selected: _fontFamily == 'Noto Sans',
                onTap: () {
                  setState(() => _fontFamily = 'Noto Sans');
                  widget.fontProvider.setFontFamily('Noto Sans');
                },
              ),
            ],
          ),
          const SizedBox(height: 20),

          Text('Font Size', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.format_size, size: 18),
              Expanded(
                child: Slider(
                  value: _fontSize.clamp(16.0, 36.0),
                  min: 16,
                  max: 36,
                  divisions: 10,
                  activeColor: AppColors.accent,
                  thumbColor: AppColors.accent,
                  label: '${_fontSize.round()}',
                  onChanged: (value) {
                    setState(() => _fontSize = value);
                    widget.fontProvider.setFontSize(value);
                  },
                ),
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '${_fontSize.round()}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _FontChip extends StatelessWidget {
  final String label;
  final String family;
  final bool selected;
  final VoidCallback onTap;

  const _FontChip({
    required this.label,
    required this.family,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(fontFamily: family.isEmpty ? null : family),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: theme.colorScheme.primaryContainer,
    );
  }
}
