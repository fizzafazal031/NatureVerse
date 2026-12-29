import 'package:nature_verse/models/animal_model.dart';
import 'package:nature_verse/services/catalog_firestore_service.dart';

/// Data access repository for NatureVerse animal catalog items.
class AnimalRepository {
  AnimalRepository({CatalogFirestoreService? catalogService})
      : _catalogService = catalogService ?? CatalogFirestoreService.instance;

  final CatalogFirestoreService _catalogService;

  List<Map<String, dynamic>> getRawAnimals() => _catalogService.getAnimals();

  List<AnimalModel> getAllAnimals() =>
      _catalogService.getAnimals().map(AnimalModel.fromMap).toList();

  List<AnimalModel> getAnimalsByType(String type) {
    return getAllAnimals()
        .where((a) => a.type.toLowerCase() == type.toLowerCase())
        .toList();
  }
}
