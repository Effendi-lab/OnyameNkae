import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/prayer.dart';
import '../providers/favorites_provider.dart';
import '../services/database_service.dart';
import '../utils/categories.dart';
import '../utils/constants.dart';
import '../utils/navigation.dart';
import '../utils/responsive.dart';
import '../widgets/prayer_list_tile.dart';
import 'prayer_detail_screen.dart';

class CategoryScreen extends StatefulWidget {
  final String category;
  final List<Prayer>? prayers;

  const CategoryScreen({super.key, required this.category, this.prayers});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final DatabaseService _db = DatabaseService();
  List<Prayer> _prayers = [];
  bool _loading = true;

  /// Only used in tablet layout — the prayer shown in the right detail pane.
  Prayer? _selectedPrayer;

  @override
  void initState() {
    super.initState();
    _loadPrayers();
  }

  Future<void> _loadPrayers() async {
    final prayers =
        widget.prayers ?? await _db.getPrayersByCategory(widget.category);
    if (mounted) {
      setState(() {
        // For Ahintasɛm (hidden words), order by the numeric `number`
        // field so the list follows the intended sequence.
        if (widget.category == PrayerCategories.ahintasemArabic) {
          _prayers = List<Prayer>.from(prayers)
            ..sort((a, b) {
              final an = int.tryParse(a.number ?? '');
              final bn = int.tryParse(b.number ?? '');
              if (an == null && bn == null) return 0;
              if (an == null) return 1;
              if (bn == null) return -1;
              return an.compareTo(bn);
            });
        } else if (nnaponSubGroups.containsKey(widget.category)) {
          // For sub-group categories (Ɔhyɛ Mpae, etc.), order by the
          // prefix list in [nnaponSubGroups] rather than alphabetically.
          final prefixes = nnaponSubGroups[widget.category]!;
          _prayers = List<Prayer>.from(prayers)
            ..sort((a, b) {
              final ai = prefixes.indexWhere((p) => a.title.startsWith(p));
              final bi = prefixes.indexWhere((p) => b.title.startsWith(p));
              if (ai == -1 && bi == -1) return a.title.compareTo(b.title);
              if (ai == -1) return 1;
              if (bi == -1) return -1;
              return ai.compareTo(bi);
            });
        } else {
          _prayers = prayers;
        }
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final favoritesProvider = context.watch<FavoritesProvider>();

    final size = MediaQuery.of(context).size;
    // The master-detail split is only for tablets in landscape. Tablet
    // portrait uses the same single-pane layout as phones.
    final useSplitLayout = shouldUseSplitLayout(size);

    return Scaffold(
      appBar: useSplitLayout
          ? null
          : AppBar(
              title: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.category,
                  style: TextStyle(color: AppColors.accent),
                ),
              ),
              elevation: 0,
              foregroundColor: AppColors.accent,
            ),
      body: useSplitLayout
          ? _buildTabletLayout(favoritesProvider)
          : _buildPhoneLayout(favoritesProvider),
    );
  }

  // ======== Phone layout ========

  Widget _buildPhoneLayout(FavoritesProvider favoritesProvider) {
    return _buildPrayerList(favoritesProvider);
  }

  // ======== Tablet landscape split layout (master-detail) ========

  Widget _buildTabletLayout(FavoritesProvider favoritesProvider) {
    final screenWidth = MediaQuery.of(context).size.width;
    // Left pane: 35% of width, capped at 400dp.
    final leftWidth = (screenWidth * 0.35).clamp(0.0, 400.0);

    final header = Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 8,
        top: MediaQuery.of(context).padding.top + 8,
        bottom: 8,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.accent),
            tooltip: 'Back',
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.category,
                style: Theme.of(
                  context,
                ).textTheme.headlineSmall?.copyWith(color: AppColors.accent),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: leftWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const Divider(height: 1, thickness: 0.5),
              Expanded(
                child: _buildPrayerList(favoritesProvider, isTablet: true),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: _selectedPrayer != null
              ? PrayerDetailBody(
                  key: ValueKey(_selectedPrayer!.id),
                  prayer: _selectedPrayer!,
                  showNavigation: true,
                  prayers: _prayers,
                  onPrayerChanged: (prayer) =>
                      setState(() => _selectedPrayer = prayer),
                )
              : _buildTabletEmptyState(),
        ),
      ],
    );
  }

  Widget _buildTabletEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.touch_app_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Select a prayer to read',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ======== Shared list (both phone and tablet) ========

  Widget _buildPrayerList(
    FavoritesProvider favoritesProvider, {
    bool isTablet = false,
  }) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_prayers.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book_outlined, size: 64),
            const SizedBox(height: 16),
            Text(
              'No prayers here yet',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    // For Nnapɔn Nna Mpae, show sub-grouped with section headers.
    if (_prayers.first.category == PrayerCategories.nnaponNnaMpae) {
      return _buildGroupedPrayerList(favoritesProvider, isTablet: isTablet);
    }

    return _buildFlatPrayerList(favoritesProvider, isTablet: isTablet);
  }

  /// Builds a grouped list with sub-headers for Nnapɔn Nna Mpae.
  Widget _buildGroupedPrayerList(
    FavoritesProvider favoritesProvider, {
    bool isTablet = false,
  }) {
    // Group prayers by sub-category based on title prefix.
    final grouped = <String, List<Prayer>>{};
    for (final prayer in _prayers) {
      String key = prayer.title;
      // Match against sub-group definitions.
      String? subGroup;
      for (final entry in nnaponSubGroups.entries) {
        for (final prefix in entry.value) {
          if (key.startsWith(prefix)) {
            subGroup = entry.key;
            break;
          }
        }
        if (subGroup != null) break;
      }
      grouped.putIfAbsent(subGroup ?? key, () => []).add(prayer);
    }

    // Sort prayers within each sub-group by the order defined in
    // _nnaponSubGroups (the prefix list order), not alphabetically.
    for (final entry in nnaponSubGroups.entries) {
      final prayers = grouped[entry.key];
      if (prayers == null || prayers.isEmpty) continue;
      final prefixes = entry.value;
      prayers.sort((a, b) {
        final ai = prefixes.indexWhere((p) => a.title.startsWith(p));
        final bi = prefixes.indexWhere((p) => b.title.startsWith(p));
        return ai.compareTo(bi);
      });
    }

    // Flatten into a list of items — each item is either a section‑header
    // label or a prayer.
    final items = <dynamic>[];
    for (final sub in nnaponSubGroups.keys) {
      final prayers = grouped.remove(sub);
      if (prayers == null || prayers.isEmpty) continue;
      items.add(sub); // section header
      items.addAll(prayers);
    }
    // Any remaining prayers that didn't match a known sub‑group.
    for (final entry in grouped.entries) {
      items.add(entry.key);
      items.addAll(entry.value);
    }

    return ListView.separated(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox.shrink(),
      itemBuilder: (context, index) {
        final item = items[index];
        if (item is String) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
            child: Text(
              item,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.accent,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          );
        }
        final prayer = item as Prayer;
        final isFav = favoritesProvider.isFavorite(prayer.id ?? -1);
        final isSelected = isTablet && _selectedPrayer?.id == prayer.id;
        return PrayerListTile(
          prayer: prayer,
          isFavorite: isFav,
          isSelected: isSelected,
          isTablet: isTablet,
          onTap: () => _onPrayerTap(prayer, isTablet: isTablet),
          onFavoriteToggle: () {
            favoritesProvider.toggleFavorite(prayer.id ?? -1);
          },
        );
      },
    );
  }

  /// Original flat list for all other categories.
  Widget _buildFlatPrayerList(
    FavoritesProvider favoritesProvider, {
    bool isTablet = false,
  }) {
    return ListView.separated(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
      itemCount: _prayers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 0),
      itemBuilder: (context, index) {
        final prayer = _prayers[index];
        final isFav = favoritesProvider.isFavorite(prayer.id ?? -1);
        final isSelected = isTablet && _selectedPrayer?.id == prayer.id;
        return PrayerListTile(
          prayer: prayer,
          isFavorite: isFav,
          isSelected: isSelected,
          isTablet: isTablet,
          onTap: () => _onPrayerTap(prayer, isTablet: isTablet),
          onFavoriteToggle: () {
            favoritesProvider.toggleFavorite(prayer.id ?? -1);
          },
        );
      },
    );
  }

  /// Handles a tap on a prayer tile: selects it (tablet) or opens the detail
  /// screen (phone).
  void _onPrayerTap(Prayer prayer, {required bool isTablet}) {
    if (isTablet) {
      setState(() => _selectedPrayer = prayer);
    } else {
      Navigator.push(
        context,
        fadeScaleRoute(PrayerDetailScreen(prayer: prayer, prayers: _prayers)),
      );
    }
  }
}
