/// Represents a plant or animal catalog entry used across Explore and Detail views.
class SpeciesItem {
  final String id;
  final String name;
  final String scientificName;
  final String category;
  final String description;
  final String image;
  final String type;
  final Map<String, dynamic> rawMap;

  const SpeciesItem({
    required this.id,
    required this.name,
    required this.scientificName,
    required this.category,
    required this.description,
    required this.image,
    required this.type,
    required this.rawMap,
  });

  factory SpeciesItem.fromMap(Map<String, dynamic> data) {
    return SpeciesItem(
      id: (data['id'] ?? data['name'] ?? '').toString(),
      name: (data['name'] ?? 'Unknown').toString(),
      scientificName: (data['scientificName'] ?? '').toString(),
      category: (data['category'] ?? 'General').toString(),
      description: (data['description'] ?? '').toString(),
      image: (data['image'] ?? '').toString(),
      type: (data['type'] ?? '').toString(),
      rawMap: Map<String, dynamic>.from(data),
    );
  }
}
