
import 'package:flutter/material.dart';

import 'package:nature_verse/viewmodels/explore_viewmodel.dart';
import 'package:nature_verse/views/plants/nature_details_screen.dart';
import 'package:nature_verse/widgets/species_image.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController searchController =
  TextEditingController();
  final ExploreViewModel _viewModel = ExploreViewModel();

  List<Map<String, dynamic>> get searchResults => _viewModel.searchResults;

  void searchNature(String query) => _viewModel.searchNature(query);

  @override
  void dispose() {
    searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Nature'),
        backgroundColor: const Color(0xFF347A45),
        foregroundColor: Colors.white,
      ),

      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              onChanged: searchNature,
              decoration: InputDecoration(
                hintText: 'Search plants or animals...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFF347A45),
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    searchController.clear();
                    searchNature('');
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(
                    color: Color(0xFF347A45),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),

          Expanded(
            child: searchController.text.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.travel_explore,
                    size: 80,
                    color: Color(0xFF347A45),
                  ),
                  SizedBox(height: 15),
                  Text(
                    'Explore the World of Nature',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Search for plants and animals',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : searchResults.isEmpty
                ? const Center(
              child: Text(
                'No results found!',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey,
                ),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: searchResults.length,
              itemBuilder: (context, index) {
                final item = searchResults[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(10),

                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: buildSpeciesImage(
                        item['image'],
                        width: 75,
                        height: 75,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (context, error, stackTrace) {
                          return const SizedBox(
                            width: 75,
                            height: 75,
                            child: Icon(
                              Icons.image_not_supported,
                            ),
                          );
                        },
                      ),
                    ),

                    title: Text(
                      item['name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(item['scientificName']),
                        const SizedBox(height: 4),
                        Text(
                          item['type'],
                          style: const TextStyle(
                            color: Color(0xFF347A45),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),

                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                    ),

                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              NatureDetailsScreen(item: item),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      ),
    );
  }
}
