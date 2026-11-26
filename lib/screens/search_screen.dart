import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/prayer.dart';
import '../services/database_service.dart';
import '../providers/favorites_provider.dart';
import '../utils/constants.dart';
import '../widgets/prayer_list_tile.dart';
import 'prayer_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final String? language;

  const SearchScreen({super.key, this.language});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final DatabaseService _db = DatabaseService();
  final TextEditingController _controller = TextEditingController();
  List<Prayer> _results = [];
  bool _hasSearched = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _search(query);
    });
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _hasSearched = false;
      });
      return;
    }

    final results = widget.language != null
        ? await _db.searchPrayersByLanguage(query.trim(), widget.language!)
        : await _db.searchPrayers(query.trim());
    if (mounted) {
      setState(() {
        _results = results;
        _hasSearched = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search prayers…',
            border: InputBorder.none,
          ),
          onChanged: _onSearchChanged,
          onSubmitted: _search,
          textInputAction: TextInputAction.search,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _search(_controller.text),
          ),
        ],
        elevation: 0,
      ),
      body: _buildBody(context),
    );
  }

  /// Group search results by category, preserving insertion order.
  List<MapEntry<String, List<Prayer>>> get _groupedResults {
    final map = <String, List<Prayer>>{};
    // Use a separate list to track key order (insertion order).
    final keys = <String>[];
    for (final prayer in _results) {
      if (!map.containsKey(prayer.category)) {
        map[prayer.category] = [];
        keys.add(prayer.category);
      }
      map[prayer.category]!.add(prayer);
    }
    return keys.map((k) => MapEntry(k, map[k]!)).toList();
  }

  Widget _buildBody(BuildContext context) {
    if (!_hasSearched) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'Type above to search prayers',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No prayers found',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    final groups = _groupedResults;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groups.length,
      itemBuilder: (context, groupIndex) {
        final category = groups[groupIndex].key;
        final prayers = groups[groupIndex].value;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category header
            Padding(
              padding: EdgeInsets.only(
                top: groupIndex == 0 ? 0 : 12,
                bottom: 2,
              ),
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  children: [
                    TextSpan(text: category),
                    TextSpan(
                      text: ' (${prayers.length})',
                      style: const TextStyle(color: AppColors.accent),
                    ),
                  ],
                ),
              ),
            ),
            // Prayers under this category
            ...prayers.map(
              (prayer) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: _PrayerSearchTile(prayer: prayer),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PrayerSearchTile extends StatelessWidget {
  final Prayer prayer;

  const _PrayerSearchTile({required this.prayer});

  @override
  Widget build(BuildContext context) {
    final favoritesProvider = context.watch<FavoritesProvider>();
    final isFav = favoritesProvider.isFavorite(prayer.id ?? -1);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        title: PrayerTileTitle(
          prayer: prayer,
          fontSize: MediaQuery.of(context).size.shortestSide >= 600 ? 20 : null,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => favoritesProvider.toggleFavorite(prayer.id ?? -1),
                child: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  size: 20,
                  color: isFav ? AppColors.accent : null,
                ),
              ),
              if (prayer.author != null && prayer.author!.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  '—',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    prayer.author!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              if (prayer.content.isNotEmpty) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.short_text,
                  size: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 2),
                Text(
                  '${prayerWordCount(prayer)}',
                  style: TextStyle(
                    fontSize: 12,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
