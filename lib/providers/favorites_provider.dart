import 'package:material_ui/material_ui.dart';
import '../models/prayer.dart';
import '../services/favorites_service.dart';

/// Provides the set of favorited prayer IDs and methods to toggle them.
class FavoritesProvider extends ChangeNotifier {
  final FavoritesService _service;
  Set<int> _favoriteIds = {};

  Set<int> get favoriteIds => _favoriteIds;

  FavoritesProvider(this._service);

  /// Load all favorited IDs from the database.
  Future<void> loadFavorites() async {
    _favoriteIds = await _service.getFavoriteIds();
    notifyListeners();
  }

  /// Toggle a prayer's favorite status.
  Future<void> toggleFavorite(int prayerId) async {
    await _service.toggleFavorite(prayerId);
    if (_favoriteIds.contains(prayerId)) {
      _favoriteIds.remove(prayerId);
    } else {
      _favoriteIds.add(prayerId);
    }
    notifyListeners();
  }

  /// Check if a prayer is favorited.
  bool isFavorite(int prayerId) => _favoriteIds.contains(prayerId);

  /// Get all favorited prayers as full objects.
  Future<List<Prayer>> getFavoritePrayers() =>
      _service.getFavoritePrayers();
}
