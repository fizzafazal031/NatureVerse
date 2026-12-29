import 'package:nature_verse/models/species_item.dart';

/// Domain model representing an animal species in the NatureVerse catalog.
class AnimalModel extends SpeciesItem {
  const AnimalModel({
    required super.id,
    required super.name,
    required super.scientificName,
    required super.category,
    required super.description,
    required super.image,
    required super.type,
    required super.rawMap,
  });

  factory AnimalModel.fromMap(Map<String, dynamic> data) {
    final base = SpeciesItem.fromMap(data);
    return AnimalModel(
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
