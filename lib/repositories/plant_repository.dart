import 'package:nature_verse/models/plant_model.dart';
import 'package:nature_verse/services/catalog_firestore_service.dart';

/// Data access repository for NatureVerse plant catalog items.
class PlantRepository {
  PlantRepository({CatalogFirestoreService? catalogService})
      : _catalogService = catalogService ?? CatalogFirestoreService.instance;

  final CatalogFirestoreService _catalogService;

  List<Map<String, dynamic>> getRawPlants() => _catalogService.getPlants();

  List<PlantModel> getAllPlants() =>
      _catalogService.getPlants().map(PlantModel.fromMap).toList();

  List<PlantModel> getPlantsByType(String type) {
    return getAllPlants()
        .where((p) => p.type.toLowerCase() == type.toLowerCase())
        .toList();
  }
}
