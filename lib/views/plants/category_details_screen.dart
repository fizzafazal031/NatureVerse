
import 'package:flutter/material.dart';
import 'package:nature_verse/services/catalog_firestore_service.dart';
import 'package:nature_verse/views/plants/nature_details_screen.dart';
import 'package:nature_verse/widgets/species_image.dart';

class CategoryDetailsScreen extends StatelessWidget {
  final String title;
  final List<String> items;
  final bool isPlant;

  const CategoryDetailsScreen({
    super.key,
    required this.title,
    required this.items,
    required this.isPlant,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFF347A45),
        foregroundColor: Colors.white,
      ),

      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,

        itemBuilder: (context, index) {
          final itemName = items[index];

          final dataList = isPlant
              ? CatalogFirestoreService.instance.getPlants()
              : CatalogFirestoreService.instance.getAnimals();

          final selectedItem = dataList.firstWhere(
                (item) =>
            item['name'].toString().toLowerCase() ==
                itemName.toLowerCase() &&
                item['type'] == title,
            orElse: () => {},
          );

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 3,

            child: ListTile(
              contentPadding: const EdgeInsets.all(10),

                leading: selectedItem.isNotEmpty
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: buildSpeciesImage(
                  selectedItem['image'],
                  width: 65,
                  height: 65,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.image_not_supported);
                  },
                ),
              )
                  : const Icon(Icons.eco, size: 40),

              title: Text(
                itemName,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              subtitle: selectedItem.isNotEmpty
                  ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((selectedItem['scientificName'] ?? '').toString().isNotEmpty)
                    Text(
                      selectedItem['scientificName'],
                      style: const TextStyle(
                        fontStyle: FontStyle.italic,
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  if ((selectedItem['description'] ?? '').toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        selectedItem['description'],
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              )
                  : null,

              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Color(0xFF347A45),
              ),

              onTap: () {
                if (selectedItem.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$itemName information not found'),
                    ),
                  );
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => NatureDetailsScreen(
                      item: selectedItem,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
