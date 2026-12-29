
import 'package:flutter/material.dart';
import 'package:nature_verse/views/plants/category_details_screen.dart';

class AnimalsScreen extends StatelessWidget {
  const AnimalsScreen({super.key});

  static const Map<String, List<String>> animalTypes = {
    'Wild Animals': [
      'Lion',
      'Tiger',
      'Elephant',
      'Giraffe',
      'Zebra',
      'Leopard',
      'Bear',
      'Wolf',
      'Fox',
      'Deer',
      'Cheetah',
      'Rhinoceros',
      'Hippopotamus',
      'Kangaroo',
      'Gorilla',
    ],

    'Pet Animals': [
      'Dog',
      'Cat',
      'Rabbit',
      'Hamster',
      'Guinea Pig',
      'Parrot',
      'Budgerigar',
      'Goldfish',
      'Turtle',
      'Ferret',
      'Canary',
      'Lovebird',
      'Gerbil',
      'Fancy Mouse',
      'Domestic Rat',
    ],

    'Farm Animals': [
      'Cow',
      'Buffalo',
      'Goat',
      'Sheep',
      'Horse',
      'Donkey',
      'Camel',
      'Chicken',
      'Duck',
      'Turkey',
      'Pig',
      'Ox',
      'Goose',
      'Quail',
      'Llama',
    ],

    'Birds': [
      'Eagle',
      'Sparrow',
      'Peacock',
      'Parrot',
      'Pigeon',
      'Owl',
      'Kingfisher',
      'Flamingo',
      'Penguin',
      'Crow',
      'Swan',
      'Woodpecker',
      'Hummingbird',
      'Ostrich',
      'Toucan',
    ],

    'Reptiles': [
      'Snake',
      'Crocodile',
      'Alligator',
      'Lizard',
      'Gecko',
      'Chameleon',
      'Tortoise',
      'Turtle',
      'Iguana',
      'Monitor Lizard',
      'Komodo Dragon',
      'Python',
      'Cobra',
      'Skink',
      'Gharial',
    ],

    'Aquatic Animals': [
      'Dolphin',
      'Whale',
      'Shark',
      'Octopus',
      'Jellyfish',
      'Sea Turtle',
      'Seahorse',
      'Starfish',
      'Stingray',
      'Seal',
      'Sea Lion',
      'Manatee',
      'Squid',
      'Sea Urchin',
      'Coral',
    ],

    'Insects': [
      'Butterfly',
      'Honey Bee',
      'Ant',
      'Ladybug',
      'Dragonfly',
      'Grasshopper',
      'Beetle',
      'Mosquito',
      'Housefly',
      'Moth',
      'Termite',
      'Wasp',
      'Cricket',
      'Firefly',
      'Cockroach',
    ],

    'Amphibians': [
      'Frog',
      'Toad',
      'Salamander',
      'Newt',
      'Tree Frog',
      'Bullfrog',
      'Poison Dart Frog',
      'Axolotl',
      'Caecilian',
      'Fire Salamander',
      'Glass Frog',
      'African Clawed Frog',
    ],

    'Fish': [
      'Goldfish',
      'Clownfish',
      'Salmon',
      'Tuna',
      'Catfish',
      'Seahorse',
      'Pufferfish',
      'Swordfish',
      'Angelfish',
      'Betta Fish',
      'Eel',
      'Manta Ray',
      'Guppy',
      'Barracuda',
      'Carp',
    ],

    'Arachnids': [
      'Black Widow Spider',
      'Tarantula',
      'Wolf Spider',
      'Jumping Spider',
      'Scorpion',
      'Tick',
      'Mite',
      'Harvestman',
      'Camel Spider',
      'Funnel-Web Spider',
    ],

    'Crustaceans & Mollusks': [
      'Crab',
      'Lobster',
      'Shrimp',
      'Crayfish',
      'Hermit Crab',
      'Krill',
      'Barnacle',
      'Snail',
      'Slug',
      'Oyster',
      'Clam',
      'Mussel',
      'Octopus',
      'Squid',
      'Cuttlefish',
    ],
  };




  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Animal Categories'),
        backgroundColor: const Color(0xFF347A45),
        foregroundColor: Colors.white,
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          categoryItem(
            context,
            'Wild Animals',
            'assets/images/Animal_Screen/Wild.png',
          ),

          categoryItem(
            context,
            'Pet Animals',
            'assets/images/Animal_Screen/Pet.png',
          ),

          categoryItem(
            context,
            'Farm Animals',
            'assets/images/Animal_Screen/Farm.png',
          ),

          categoryItem(
            context,
            'Birds',
            'assets/images/Animal_Screen/Birds.png',
          ),

          categoryItem(
            context,
            'Reptiles',
            'assets/images/Animal_Screen/Reptiles.png',
          ),

          categoryItem(
            context,
            'Aquatic Animals',
            'assets/images/Animal_Screen/Aquatic.png',
          ),

          categoryItem(
            context,
            'Insects',
            'assets/images/Animal_Screen/Insects.png',
          ),

          categoryItem(
            context,
            'Amphibians',
            'assets/images/Animal_Screen/Amphibians.png',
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
                items: animalTypes[name]!,
                isPlant: false,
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
