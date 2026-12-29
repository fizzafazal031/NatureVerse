
import 'package:flutter/material.dart';
import 'package:nature_verse/views/plants/category_details_screen.dart';

class PlantsScreen extends StatelessWidget {
  const PlantsScreen({super.key});

  static const Map<String, List<String>> plantTypes = {

    // 1. Indoor Plants
    'Indoor Plants': [
      'Money Plant',
      'Snake Plant',
      'Peace Lily',
      'Spider Plant',
      'Areca Palm',
      'ZZ Plant',
      'Rubber Plant',
      'Boston Fern',
      'Monstera',
      'Dracaena',
      'Chinese Evergreen',
      'Philodendron',
      'Calathea',
      'Pilea',
    ],

    // 2. Outdoor Plants
    'Outdoor Plants': [
      'Croton',
      'Coleus',
      'Cordyline',
      'Bird of Paradise',
      'Agave',
      'Yucca',
      'Ficus',
      'Lantana',
      'Duranta',
      'Castor Plant',
      'Canna Lily',
      'Elephant Ear Plant',
    ],

    // 3. Medicinal Plants
    'Medicinal Plants': [
      'Neem',
      'Tulsi',
      'Aloe Vera',
      'Mint',
      'Ashwagandha',
      'Turmeric',
      'Ginger',
      'Lemongrass',
      'Amla',
      'Giloy',
      'Rosemary',
      'Chamomile',
      'Lavender',
      'Thyme',
    ],

    // 4. Fruit Plants
    'Fruit Plants': [
      'Mango',
      'Apple',
      'Guava',
      'Lemon',
      'Orange',
      'Pomegranate',
      'Banana',
      'Papaya',
      'Grapes',
      'Strawberry',
      'Watermelon',
      'Peach',
      'Pear',
      'Fig',
      'Date Palm',
    ],

    // 5. Vegetable Plants
    'Vegetable Plants': [
      'Tomato',
      'Potato',
      'Onion',
      'Brinjal',
      'Cucumber',
      'Chili',
      'Spinach',
      'Carrot',
      'Cabbage',
      'Cauliflower',
      'Okra',
      'Peas',
      'Capsicum',
      'Broccoli',
      'Lettuce',
      'Garlic',
    ],

    // 6. Cactus & Succulents
    'Cactus & Succulents': [
      'Saguaro Cactus',
      'Barrel Cactus',
      'Bunny Ear Cactus',
      'Christmas Cactus',
      'Echeveria',
      'Jade Plant',
      'Haworthia',
      'Sedum',
      'String of Pearls',
      'Kalanchoe',
    ],

    // 7. Flowering Plants
    'Flowering Plants': [
      'Rose',
      'Sunflower',
      'Marigold',
      'Hibiscus',
      'Jasmine',
      'Tulip',
      'Lily',
      'Orchid',
      'Daisy',
      'Petunia',
      'Bougainvillea',
      'Plumeria',
      'Gardenia',
      'Ixora',
      'Daffodil',
    ],

    // 8. Trees
    'Trees': [
      'Banyan Tree',
      'Peepal Tree',
      'Oak Tree',
      'Maple Tree',
      'Pine Tree',
      'Cedar Tree',
      'Eucalyptus Tree',
      'Coconut Palm',
      'Shisham Tree',
      'Acacia Tree',
      'Mulberry Tree',
      'Ashoka Tree',
      'Gulmohar Tree',
      'Moringa Tree',
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plant Categories'),
        backgroundColor: const Color(0xFF347A45),
        foregroundColor: Colors.white,
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          categoryItem(
            context,
            'Indoor Plants',
            'assets/images/Plant_Screen/Indoor.png',
          ),

          categoryItem(
            context,
            'Outdoor Plants',
            'assets/images/Plant_Screen/Outdoor.png',
          ),

          categoryItem(
            context,
            'Medicinal Plants',
            'assets/images/Plant_Screen/Medicinal.png',
          ),

          categoryItem(
            context,
            'Fruit Plants',
            'assets/images/Plant_Screen/Fruit.png',
          ),

          categoryItem(
            context,
            'Vegetable Plants',
            'assets/images/Plant_Screen/Vegetable.png',
          ),

          categoryItem(
            context,
            'Cactus & Succulents',
            'assets/images/Plant_Screen/Cactus & Succulents.png',
          ),

          categoryItem(
            context,
            'Flowering Plants',
            'assets/images/Plant_Screen/Flowering.png',
          ),

          categoryItem(
            context,
            'Trees',
            'assets/images/Plant_Screen/Trees.png',
          ),
        ],
      ),
    );
  }

  Widget categoryItem(
      BuildContext context,
      String name,
      String imagePath,
      ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CategoryDetailsScreen(
                title: name,
                items: plantTypes[name]!,
                isPlant: true,
              ),
            ),
          );
        },

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              imagePath,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox(
                  height: 180,
                  child: Center(
                    child: Text('Image failed to load'),
                  ),
                );
              },
            ),

            Padding(
              padding: const EdgeInsets.all(15),
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
