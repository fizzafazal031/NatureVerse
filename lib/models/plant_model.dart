import 'package:nature_verse/models/species_item.dart';

/// Domain model representing a plant species in the NatureVerse catalog.
class PlantModel extends SpeciesItem {
  const PlantModel({
    required super.id,
    required super.name,
    required super.scientificName,
    required super.category,
    required super.description,
    required super.image,
    required super.type,
    required super.rawMap,
  });

  factory PlantModel.fromMap(Map<String, dynamic> data) {
    final base = SpeciesItem.fromMap(data);
    return PlantModel(
      id: base.id,
      name: base.name,
      scientificName: base.scientificName,
      category: base.category,
      description: base.description,
      image: base.image,
      type: base.type,
      rawMap: base.rawMap,
    );
  }
}
