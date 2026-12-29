import 'package:flutter/foundation.dart';

import '../services/catalog_firestore_service.dart';

typedef CatalogLoader = List<Map<String, dynamic>> Function();

/// ViewModel handling search over the NatureVerse plant and animal catalog.
class ExploreViewModel extends ChangeNotifier {
  final CatalogLoader _loadPlants;
  final CatalogLoader _loadAnimals;

  ExploreViewModel({
    CatalogLoader? loadPlants,
    CatalogLoader? loadAnimals,
  })  : _loadPlants = loadPlants ?? CatalogFirestoreService.instance.getPlants,
        _loadAnimals =
            loadAnimals ?? CatalogFirestoreService.instance.getAnimals;

  List<Map<String, dynamic>> _searchResults = [];
  String _query = '';

  List<Map<String, dynamic>> get searchResults => _searchResults;
  String get query => _query;

  void searchNature(String rawQuery) {
    _query = rawQuery;
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      _searchResults = [];
    } else {
      final lowerQuery = trimmed.toLowerCase();
      final allData = [
        ..._loadPlants(),
        ..._loadAnimals(),
      ];

      _searchResults = allData.where((item) {
        final name = (item['name'] ?? '').toString().toLowerCase();
        final scientific =
            (item['scientificName'] ?? '').toString().toLowerCase();
        final type = (item['type'] ?? '').toString().toLowerCase();

        return name.contains(lowerQuery) ||
            scientific.contains(lowerQuery) ||
            type.contains(lowerQuery);
      }).toList();
    }
    notifyListeners();
  }
}
