import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:nature_verse/services/favorite_provider.dart';

/// ViewModel wrapping FavoriteProvider for FavoritesScreen.
class FavoritesViewModel extends ChangeNotifier {
  final FavoriteProvider _provider;

  FavoritesViewModel({FavoriteProvider? provider})
      : _provider = provider ?? FavoriteProvider.instance {
    _provider.addListener(_onProviderChanged);
  }

  bool get isUnauthenticated =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser == null;

  List<Map<String, dynamic>> get favorites => _provider.favorites;
  bool get isLoading => _provider.isLoading;

  bool isFavorite(String id) => _provider.isFavorite(id);

  Future<void> toggleFavorite(Map<String, dynamic> item) =>
      _provider.toggleFavorite(item);

  void _onProviderChanged() => notifyListeners();

  @override
  void dispose() {
    _provider.removeListener(_onProviderChanged);
    super.dispose();
  }
}
