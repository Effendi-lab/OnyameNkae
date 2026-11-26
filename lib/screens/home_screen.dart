import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/prayer.dart';
import '../providers/favorites_provider.dart';
import '../services/database_service.dart';
import '../services/preferences_service.dart';
import '../utils/categories.dart';
import '../utils/constants.dart';
import '../utils/navigation.dart';
import '../widgets/prayer_list_tile.dart';
import 'category_screen.dart';
import 'prayer_detail_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final DatabaseService _db = DatabaseService();
  List<String> _categories = [];
  List<String> _languages = [];
  String? _selectedLanguage;
  bool _loading = true;
  late TabController _tabController;

  /// Sub-group keys used for section headings on the home screen.
  /// The canonical definition lives in `utils/categories.dart`.
  static List<String> get _nnaponSubGroupKeys => nnaponSubGroups.keys.toList();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();

    // Apply "keep screen on" setting from preferences.
    // Must run after the first frame so the platform Activity is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prefs = context.read<PreferencesService>();
      if (prefs.getKeepScreenOn()) {
        WakelockPlus.enable();
      } else {
        WakelockPlus.disable();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final prefs = context.read<PreferencesService>();
      final persisted = prefs.getLanguage();
      final languages = await _db.getLanguages();
      // Default to the first language if none persisted, or if the
      // persisted value no longer exists in the database.
      final selected = (persisted != null && languages.contains(persisted))
          ? persisted
          : (languages.isNotEmpty ? languages.first : null);
      if (mounted) {
        setState(() {
          _languages = languages;
          _selectedLanguage = selected;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    await _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = _selectedLanguage != null
          ? await _db.getCategoriesByLanguage(_selectedLanguage!)
          : await _db.getCategories();
      if (mounted) {
        setState(() {
          _categories = categories;
          _loading = false;
        });
      }
    } catch (_) {
      // Fallback: load all categories without language filter.
      try {
        final categories = await _db.getCategories();
        if (mounted) {
          setState(() {
            _categories = categories;
            _loading = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _loading = false);
      }
    }
  }

  Future<void> _onLanguageChanged(String? language) async {
    if (language == null || language == _selectedLanguage) return;
    final prefs = context.read<PreferencesService>();
    await prefs.setLanguage(language);
    setState(() {
      _selectedLanguage = language;
      _loading = true;
    });
    await _loadCategories();
  }

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchScreen(language: _selectedLanguage),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Use read (not watch): the categories tab renders no favorite state, so
    // the home screen should not rebuild when a favorite is toggled.
    // _FavoritesTab manages its own rebuilds via a listener.
    final favoritesProvider = context.read<FavoritesProvider>();
    final isTablet = MediaQuery.of(context).size.shortestSide >= 600;

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            backgroundColor: Theme.of(context).colorScheme.surface,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            title: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _selectedLanguage == 'Dangme'
                    ? "Bahá'í Kuaefami"
                    : _selectedLanguage == 'Twi'
                    ? "Bahá'í Mpae"
                    : 'Prayers',
                style: TextStyle(
                  fontSize: isTablet ? 22 : 18,
                  color: AppColors.accent,
                ),
              ),
            ),
            titleSpacing: 16,
            pinned: true,
            floating: true,
            actions: [
              // Only show search and language on Categories tab.
              // Wrapped in AnimatedBuilder so icons appear/disappear
              // instantly mid-swipe without a full-widget rebuild.
              AnimatedBuilder(
                animation: _tabController.animation!,
                builder: (context, _) {
                  if (_tabController.animation!.value < 0.5) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.search,
                            size: 28,
                            color: AppColors.accent,
                          ),
                          tooltip: 'Search prayers',
                          onPressed: _openSearch,
                        ),
                        PopupMenuButton<String>(
                          icon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.translate,
                                size: 24,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                _selectedLanguage ?? '',
                                style: TextStyle(
                                  fontSize: isTablet ? 16 : 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          tooltip: 'Filter by language',
                          onSelected: _onLanguageChanged,
                          itemBuilder: (context) => _languages.map((lang) {
                            return PopupMenuItem(
                              value: lang,
                              child: Row(
                                children: [
                                  Icon(
                                    lang == _selectedLanguage
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    size: 18,
                                    color: lang == _selectedLanguage
                                        ? AppColors.accent
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(lang),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              IconButton(
                icon: const Icon(
                  Icons.settings_outlined,
                  size: 28,
                  color: AppColors.accent,
                ),
                tooltip: 'Settings',
                onPressed: _openSettings,
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppColors.accent,
              unselectedLabelColor: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant,
              tabs: const [
                Tab(icon: Icon(Icons.menu_book)),
                Tab(icon: Icon(Icons.favorite)),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            // ── Categories Tab ──
            _buildCategoriesTab(isTablet: isTablet),
            // ── Favorites Tab ──
            _FavoritesTab(favoritesProvider: favoritesProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesTab({bool isTablet = false}) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_categories.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bookmark_border,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              _selectedLanguage != null
                  ? 'No prayers in $_selectedLanguage'
                  : 'No categories found',
              style: TextStyle(
                fontSize: isTablet ? 22 : 18,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final showTwiSections =
        _selectedLanguage == null || _selectedLanguage == 'Twi';
    final showBeNguaSection =
        _selectedLanguage == null || _selectedLanguage == 'Dangme';
    final showKokomiMunyuhiSection =
        _selectedLanguage == null || _selectedLanguage == 'Dangme';

    final regularCategories =
        <String>[
          for (final c in _categories)
            if (c != PrayerCategories.nnaponNnaMpae &&
                c != PrayerCategories.ahintasemArabic &&
                c != PrayerCategories.beNguaYemiKuaefami &&
                !hiddenCategoryNames.contains(c))
              c,
        ]..sort((a, b) {
          // "Nnianim" always first.
          if (a == PrayerCategories.nnianim) return -1;
          if (b == PrayerCategories.nnianim) return 1;
          return a.compareTo(b);
        });

    final items = <_HomeListItem>[
      for (final category in regularCategories)
        _HomeListItem(type: _HomeItemType.tile, category: category),
      if (showBeNguaSection)
        _HomeListItem(
          type: _HomeItemType.bengua,
          child: _buildBeNguaSection(isTablet: isTablet),
        ),
      if (showKokomiMunyuhiSection)
        _HomeListItem(
          type: _HomeItemType.kokomimunyuhi,
          child: _buildKokomiMunyuhiSection(isTablet: isTablet),
        ),
      if (showTwiSections) ...[
        _HomeListItem(
          type: _HomeItemType.nnapon,
          child: _buildNnaponSection(isTablet: isTablet),
        ),
        _HomeListItem(
          type: _HomeItemType.ahintasem,
          child: _buildAhintasemSection(isTablet: isTablet),
        ),
      ],
    ];

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1, thickness: 0.5),
      itemBuilder: (context, index) {
        final item = items[index];
        if (item.type == _HomeItemType.nnapon ||
            item.type == _HomeItemType.ahintasem ||
            item.type == _HomeItemType.bengua ||
            item.type == _HomeItemType.kokomimunyuhi) {
          return item.child!;
        }
        return _buildCategoryTile(item.category!, isTablet: isTablet);
      },
    );
  }

  Widget _buildCategoryTile(String category, {bool isTablet = false}) {
    return ListTile(
      title: Text(
        category,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontSize: isTablet ? 20 : null,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: () {
        Navigator.push(
          context,
          instantRoute(CategoryScreen(category: category)),
        );
      },
    );
  }

  /// Builds the expanded accordion section for Nnapɔn Nna Mpae.
  Widget _buildNnaponSection({bool isTablet = false}) {
    final theme = Theme.of(context);

    final subGroups = _nnaponSubGroupKeys;
    final sections = <Widget>[];
    for (int i = 0; i < subGroups.length; i++) {
      sections.add(_buildSubGroupLink(subGroups[i], isTablet: isTablet));
      if (i < subGroups.length - 1) {
        sections.add(const Divider(height: 1, thickness: 0.5));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            PrayerCategories.nnaponNnaMpae,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: isTablet ? 22 : null,
            ),
          ),
        ),
        const Divider(height: 1, thickness: 0.5),
        ...sections,
        const SizedBox(height: 4),
      ],
    );
  }

  /// Builds the Ahintasɛm section with a link to the hidden words category.
  Widget _buildAhintasemSection({bool isTablet = false}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Ahintasɛm',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: isTablet ? 22 : null,
            ),
          ),
        ),
        const Divider(height: 1, thickness: 0.5),
        _buildSubGroupLink(
          PrayerCategories.ahintasemArabic,
          isTablet: isTablet,
        ),
        const Divider(height: 1, thickness: 0.5),
        const SizedBox(height: 4),
      ],
    );
  }

  /// Builds the Be Ngua Yemi Kuaefami section for Dangme.
  Widget _buildBeNguaSection({bool isTablet = false}) {
    final theme = Theme.of(context);

    final subGroups = beNguaSubGroups;
    final sections = <Widget>[];
    for (int i = 0; i < subGroups.length; i++) {
      sections.add(_buildSubGroupLink(subGroups[i], isTablet: isTablet));
      if (i < subGroups.length - 1) {
        sections.add(const Divider(height: 1, thickness: 0.5));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            PrayerCategories.beNguaYemiKuaefami,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: isTablet ? 22 : null,
            ),
          ),
        ),
        const Divider(height: 1, thickness: 0.5),
        ...sections,
        const SizedBox(height: 4),
      ],
    );
  }

  /// Builds the Kɔkɔmi Munyuhi section for Dangme.
  Widget _buildKokomiMunyuhiSection({bool isTablet = false}) {
    final theme = Theme.of(context);

    final subGroups = kokomiMunyuhiSubGroups;
    final sections = <Widget>[];
    for (int i = 0; i < subGroups.length; i++) {
      sections.add(_buildSubGroupLink(subGroups[i], isTablet: isTablet));
      if (i < subGroups.length - 1) {
        sections.add(const Divider(height: 1, thickness: 0.5));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            PrayerCategories.kokomiMunyuhi,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: isTablet ? 22 : null,
            ),
          ),
        ),
        const Divider(height: 1, thickness: 0.5),
        ...sections,
        const Divider(height: 1, thickness: 0.5),
        const SizedBox(height: 40),
      ],
    );
  }

  /// A tappable link inside the Nnapɔn section that opens the category or,
  /// for single-prayer subgroups, the detail screen directly.
  Widget _buildSubGroupLink(String category, {bool isTablet = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      title: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          category,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            fontSize: isTablet ? 20 : null,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      onTap: () async {
        // Single-prayer subgroups — navigate directly to the detail screen
        // instead of an intermediate category list.
        if (singlePrayerSubGroups.contains(category)) {
          final prayers = await _db.getPrayersByCategory(category);
          if (prayers.isNotEmpty && mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PrayerDetailScreen(prayer: prayers.first),
              ),
            );
            return;
          }
          // Fall through to CategoryScreen if the prayer wasn't found.
        }
        if (mounted) {
          Navigator.push(
            context,
            instantRoute(CategoryScreen(category: category)),
          );
        }
      },
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────
// Helper types for the categories tab item list.
// ──────────────────────────────────────────────────────────────────────────

enum _HomeItemType { tile, nnapon, ahintasem, bengua, kokomimunyuhi }

class _HomeListItem {
  final _HomeItemType type;
  final String? category;
  final Widget? child;
  const _HomeListItem({required this.type, this.category, this.child});
}

// ──────────────────────────────────────────────────────────────────────────

class _FavoritesTab extends StatefulWidget {
  final FavoritesProvider favoritesProvider;

  const _FavoritesTab({required this.favoritesProvider});

  @override
  State<_FavoritesTab> createState() => _FavoritesTabState();
}

class _FavoritesTabState extends State<_FavoritesTab> {
  List<Prayer> _prayers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPrayers();
    widget.favoritesProvider.addListener(_onFavoritesChanged);
  }

  @override
  void dispose() {
    widget.favoritesProvider.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  Future<void> _loadPrayers() async {
    final prayers = await widget.favoritesProvider.getFavoritePrayers();
    if (mounted) {
      setState(() {
        _prayers = prayers;
        _loading = false;
      });
    }
  }

  void _onFavoritesChanged() {
    // Reload from the DB whenever a favorite is toggled anywhere in the app.
    _loadPrayers();
  }

  Future<void> _unfavorite(int prayerId) async {
    // Remove from the local list immediately for instant UI feedback.
    // The _onFavoritesChanged listener will pick up the DB state,
    // but by removing now the user sees the change right away.
    setState(() {
      _prayers.removeWhere((p) => p.id == prayerId);
    });
    await widget.favoritesProvider.toggleFavorite(prayerId);
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.shortestSide >= 600;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final prayers = _prayers;

    if (prayers.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_border,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No favorites yet',
              style: TextStyle(
                fontSize: isTablet ? 22 : 18,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the heart ♥ on any prayer to add it here',
              style: TextStyle(
                fontSize: isTablet ? 16 : 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
      itemCount: prayers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 0),
      itemBuilder: (context, index) {
        final prayer = prayers[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            title: PrayerTileTitle(
              prayer: prayer,
              fontSize: isTablet ? 20 : null,
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _unfavorite(prayer.id ?? -1),
                    child: Icon(
                      Icons.favorite,
                      size: 20,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Category + hyphen + author — auto-shrinks to fit one line.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        prayer.author != null && prayer.author!.isNotEmpty
                            ? '${prayer.category} — ${prayer.author}'
                            : prayer.category,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: isTablet ? 14 : 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  if (prayer.content.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.short_text,
                      size: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${prayerWordCount(prayer)}',
                      style: TextStyle(
                        fontSize: isTablet ? 14 : 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      PrayerDetailScreen(prayer: prayer, showNavigation: false),
                ),
              );
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
    );
  }
}
