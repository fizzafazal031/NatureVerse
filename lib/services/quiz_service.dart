import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'notification_service.dart';

class QuizQuestion {
  final String category;
  final String question;
  final List<String> options;
  final int answer;
  final String explanation;

  const QuizQuestion({
    required this.category,
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
  });
}

class QuizCategoryInfo {
  final String id;
  final String title;
  final String subtitle;

  const QuizCategoryInfo({
    required this.id,
    required this.title,
    required this.subtitle,
  });
}

/// Manages categorized nature quizzes and per-user quiz results in Firestore
/// under `users/{uid}/quiz_results`.
class QuizService {
  QuizService._();

  static final QuizService instance = QuizService._();

  static const List<QuizCategoryInfo> categories = [
    QuizCategoryInfo(
      id: 'All Nature',
      title: 'All Nature Mix',
      subtitle: '10 mixed questions across plants, animals & diseases',
    ),
    QuizCategoryInfo(
      id: 'Plants',
      title: 'Plants & Trees',
      subtitle: 'Indoor, medicinal, flowering & tree biology',
    ),
    QuizCategoryInfo(
      id: 'Animals',
      title: 'Wild, Pet & Farm Animals',
      subtitle: 'Mammals, habitats, diets & behaviors',
    ),
    QuizCategoryInfo(
      id: 'Plant Diseases',
      title: 'Plant Health & Diseases',
      subtitle: 'Leaf symptoms, blights, mildews & care',
    ),
    QuizCategoryInfo(
      id: 'Birds & Insects',
      title: 'Birds & Insects',
      subtitle: 'Pollinators, flight, metamorphosis & feathers',
    ),
    QuizCategoryInfo(
      id: 'Aquatic & Reptiles',
      title: 'Aquatic & Reptiles',
      subtitle: 'Ocean life, amphibians & cold-blooded species',
    ),
  ];

  static const List<QuizQuestion> _bank = [
    // ==================== PLANTS (10) ====================
    QuizQuestion(
      category: 'Plants',
      question: 'Which scientific name belongs to the Money Plant (Golden Pothos)?',
      options: ['Rosa rubiginosa', 'Epipremnum aureum', 'Dracaena trifasciata', 'Helianthus annuus'],
      answer: 1,
      explanation: 'Money Plant (Golden Pothos) is scientifically named Epipremnum aureum.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'Which part of a plant primarily absorbs water and dissolved minerals from soil?',
      options: ['Leaves', 'Flowers', 'Roots', 'Petals'],
      answer: 2,
      explanation: 'Root hairs absorb water and minerals from the surrounding soil.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'Which gas do green plants absorb from the air during photosynthesis?',
      options: ['Oxygen', 'Carbon Dioxide', 'Nitrogen', 'Helium'],
      answer: 1,
      explanation: 'Plants take in carbon dioxide through leaf stomata to produce sugars.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'Which indoor plant is well known for storing water in underground rhizomes and tolerating low light?',
      options: ['ZZ Plant', 'Sunflower', 'Marigold', 'Mango Tree'],
      answer: 0,
      explanation: 'Zamioculcas zamiifolia (ZZ Plant) stores water in thick underground rhizomes.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'Which medicinal herb is also known as Holy Basil?',
      options: ['Neem', 'Tulsi', 'Mint', 'Lemongrass'],
      answer: 1,
      explanation: 'Tulsi (Ocimum tenuiflorum) is widely known as Holy Basil.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'Why does a young Sunflower head turn from east to west during the day?',
      options: ['Heliotropism', 'Germination', 'Dormancy', 'Pollination'],
      answer: 0,
      explanation: 'Young sunflower buds follow the sun across the sky through heliotropism.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'Botanically, which popular kitchen ingredient is classified as a berry fruit?',
      options: ['Carrot', 'Potato', 'Tomato', 'Onion'],
      answer: 2,
      explanation: 'A tomato develops from a flower ovary with seeds inside, making it a botanical berry.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'Which tree sends down aerial roots from its branches that thicken into supporting trunks?',
      options: ['Pine Tree', 'Banyan Tree', 'Maple Tree', 'Coconut Palm'],
      answer: 1,
      explanation: 'Ficus benghalensis (Banyan Tree) drops aerial prop roots that form new trunks.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'What is the white hood-like structure around a Peace Lily flower spike called?',
      options: ['Spathe', 'Rhizome', 'Tuber', 'Cone'],
      answer: 0,
      explanation: 'A Peace Lily produces a modified white leaf bract called a spathe.',
    ),
    QuizQuestion(
      category: 'Plants',
      question: 'How do Boston Ferns naturally reproduce instead of producing seeds?',
      options: ['Bulbs', 'Spores', 'Acorns', 'Runners'],
      answer: 1,
      explanation: 'Ferns produce tiny spores on the undersides of their fronds.',
    ),

    // ==================== ANIMALS (10) ====================
    QuizQuestion(
      category: 'Animals',
      question: 'Which big cat is the fastest land mammal on Earth?',
      options: ['Lion', 'Leopard', 'Cheetah', 'Tiger'],
      answer: 2,
      explanation: 'Cheetahs can sprint at speeds exceeding 100 km/h in short bursts.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'What is a social family group of lions called?',
      options: ['Pack', 'Pride', 'Flock', 'Pod'],
      answer: 1,
      explanation: 'Lions live and hunt cooperatively in groups called prides.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'Which nutrient must Guinea Pigs receive daily from food because they cannot make it themselves?',
      options: ['Vitamin C', 'Vitamin D', 'Iron', 'Calcium'],
      answer: 0,
      explanation: 'Like humans, guinea pigs require dietary vitamin C from fresh greens and veggies.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'What does a dromedary camel primarily store inside its hump?',
      options: ['Liquid water', 'Concentrated fat', 'Air', 'Sand'],
      answer: 1,
      explanation: 'A camel hump stores fat tissue that serves as a concentrated energy reserve.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'Which wild canine is famous for cooperative pack hunting and howling communication?',
      options: ['Red Fox', 'Gray Wolf', 'Hyena', 'Badger'],
      answer: 1,
      explanation: 'Gray wolves (Canis lupus) live and coordinate hunts in structured packs.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'Why do farm pigs wallow in mud during hot weather?',
      options: ['To sharpen hooves', 'They lack functional sweat glands', 'To catch fish', 'To hide from birds'],
      answer: 1,
      explanation: 'Pigs have very few sweat glands, so mud cooling protects them from heat and sunburn.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'Which animal is uniquely equipped with a 45 cm dark prehensile tongue for browsing acacia trees?',
      options: ['Zebra', 'Giraffe', 'Kangaroo', 'Rhinoceros'],
      answer: 1,
      explanation: 'Giraffes use their long tough tongues to strip leaves from thorny acacia branches.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'What protein makes up a rhinoceros horn?',
      options: ['Ivory', 'Bone', 'Keratin', 'Calcium'],
      answer: 2,
      explanation: 'Rhino horns consist of compacted keratin—the same protein found in hair and nails.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'Which marsupial sleeps up to 18 hours a day and feeds almost exclusively on eucalyptus leaves?',
      options: ['Red Kangaroo', 'Koala', 'Wombat', 'Otter'],
      answer: 1,
      explanation: 'Koalas digest fibrous, low-energy eucalyptus leaves slowly while resting in trees.',
    ),
    QuizQuestion(
      category: 'Animals',
      question: 'Which farm animal is known for having rectangular horizontal pupils giving a ~320° field of view?',
      options: ['Horse', 'Goat', 'Camel', 'Donkey'],
      answer: 1,
      explanation: 'Goats and sheep have horizontal rectangular pupils that help scan wide horizons for predators.',
    ),

    // ==================== PLANT DISEASES (10) ====================
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'Which visual symptom is classic for Tomato or Potato Early Blight?',
      options: [
        'Dark brown spots with concentric bullseye rings',
        'Bright blue powder on petals',
        'White silk webbing',
        'Hollow stems',
      ],
      answer: 0,
      explanation: 'Alternaria solani creates concentric target-board rings on older lower leaves.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'What causes Powdery Mildew on squash and cherry leaves?',
      options: ['Aphid bites', 'Fungal infection forming white powder patches', 'Over-fertilizing with iron', 'Frostbite'],
      answer: 1,
      explanation: 'Powdery mildew fungi grow a white powdery mycelium across leaf surfaces.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'Which insect spreads Tomato Yellow Leaf Curl Virus (TYLCV) between tomato plants?',
      options: ['Ladybugs', 'Silverleaf whiteflies', 'Earthworms', 'Honey bees'],
      answer: 1,
      explanation: 'Whiteflies (Bemisia tabaci) transmit TYLCV while feeding on plant sap.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'Why should you water tomato plants at soil level instead of overhead?',
      options: [
        'To reduce splash-spread of fungal and bacterial spores',
        'Leaves cannot tolerate sunlight',
        'Roots dislike moisture',
        'To attract caterpillars',
      ],
      answer: 0,
      explanation: 'Keeping foliage dry reduces spore germination and soil-splash diseases like Septoria and blight.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'Which crop disease is caused by the oomycete Phytophthora infestans in cool, wet weather?',
      options: ['Late Blight', 'Cedar Apple Rust', 'Powdery Mildew', 'Leaf Scorch'],
      answer: 0,
      explanation: 'Phytophthora infestans causes Late Blight on potatoes and tomatoes.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'Which two host plants are required to complete the life cycle of Cedar Apple Rust?',
      options: ['Apple and Cedar/Juniper', 'Corn and Wheat', 'Tomato and Grape', 'Rice and Potato'],
      answer: 0,
      explanation: 'Cedar apple rust alternates between apple/crabapple trees and juniper/cedar trees.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'Tiny yellow stippling and fine silky webbing beneath tomato leaves usually indicate:',
      options: ['Two-spotted spider mites', 'Powdery mildew', 'Apple scab', 'Rice blast'],
      answer: 0,
      explanation: 'Spider mites pierce leaf cells to suck sap, leaving yellow stippling and fine webbing.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'Which symptom characterizes Grape Esca (Black Measles) on leaves?',
      options: ['Tiger-stripe interveinal yellowing/reddening', 'Silver powder', 'Purple galls', 'Diamond lesions'],
      answer: 0,
      explanation: 'Esca causes distinct tiger-stripe discoloration between grape leaf veins.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'What is a key preventive step against Potato Early Blight and Tomato Septoria Leaf Spot?',
      options: [
        'Crop rotation and mulching the soil base',
        'Crowding plants closely',
        'Leaving infected leaves on the ground',
        'Watering late at night overhead',
      ],
      answer: 0,
      explanation: 'Mulching blocks spore splash and crop rotation breaks overwintering pathogen cycles.',
    ),
    QuizQuestion(
      category: 'Plant Diseases',
      question: 'Diamond- or spindle-shaped lesions with gray centers on rice leaves point to which disease?',
      options: ['Rice Blast', 'Wheat Stripe Rust', 'Corn Common Rust', 'Peach Bacterial Spot'],
      answer: 0,
      explanation: 'Rice Blast (Magnaporthe oryzae) produces characteristic diamond-shaped leaf lesions.',
    ),

    // ==================== BIRDS & INSECTS (10) ====================
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'Which tiny bird is capable of sustained hovering and flying backward?',
      options: ['Sparrow', 'Hummingbird', 'Kingfisher', 'Crow'],
      answer: 1,
      explanation: 'Hummingbirds beat their wings in a rapid figure-eight motion to hover and fly backward.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'How do Honey Bees communicate the direction and distance of flower patches to hive mates?',
      options: ['Waggle dance', 'Tail feathers', 'Echolocation', 'Bioluminescence'],
      answer: 0,
      explanation: 'Worker honey bees perform a figure-eight waggle dance inside the hive.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'Why are Ladybugs prized by gardeners and organic farmers?',
      options: [
        'They eat thousands of plant-damaging aphids',
        'They dig deep root tunnels',
        'They pollinate only cacti',
        'They produce beeswax',
      ],
      answer: 0,
      explanation: 'Both adult ladybugs and their larvae feed voraciously on aphids and scale insects.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'Where do Flamingos get their distinctive pink plumage color?',
      options: ['Sunlight reflection', 'Carotenoid pigments in algae and shrimp', 'Cold water', 'Salt crystals'],
      answer: 1,
      explanation: 'Flamingos hatch gray-white and turn pink from pigments in their food.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'Approximately how far can an Owl rotate its head without injuring blood vessels?',
      options: ['90 degrees', '120 degrees', '270 degrees', '360 degrees'],
      answer: 2,
      explanation: 'Flexible neck vertebrae allow owls to turn their heads up to 270 degrees.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'What chemical process allows Fireflies to flash cold yellow-green light at night?',
      options: ['Photosynthesis', 'Bioluminescence', 'Fluorescence', 'Combustion'],
      answer: 1,
      explanation: 'Fireflies produce light efficiently through a luciferin-luciferase bioluminescent reaction.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'Which fast-flying wetland insect catches over 95% of the aerial prey it chases?',
      options: ['Dragonfly', 'Grasshopper', 'Termite', 'Housefly'],
      answer: 0,
      explanation: 'Dragonflies predict prey trajectories mid-air with huge wrap-around compound eyes.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'Which streamlined diving bird inspired the nose-cone design of Japan\'s Shinkansen bullet train?',
      options: ['Common Kingfisher', 'Peacock', 'Ostrich', 'Toucan'],
      answer: 0,
      explanation: 'The kingfisher\'s wedge-shaped beak enters water cleanly with almost no splash.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'What are the hard protective front wing covers of Beetles called?',
      options: ['Elytra', 'Cilia', 'Glochids', 'Spathes'],
      answer: 0,
      explanation: 'Beetles fold delicate flight wings underneath armored front wing cases called elytra.',
    ),
    QuizQuestion(
      category: 'Birds & Insects',
      question: 'Which bird lays the largest eggs of any living bird species?',
      options: ['Eagle', 'Penguin', 'Ostrich', 'Swan'],
      answer: 2,
      explanation: 'The flightless Ostrich lays eggs averaging about 1.4 kg.',
    ),

    // ==================== AQUATIC & REPTILES (10) ====================
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'Which marine animal is the largest mammal known to have ever lived?',
      options: ['Great White Shark', 'Blue Whale', 'Manta Ray', 'Dolphin'],
      answer: 1,
      explanation: 'Blue Whales reach up to 30 meters long and are the largest animals on Earth.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'What is a larval baby frog before metamorphosis called?',
      options: ['Cub', 'Tadpole', 'Calf', 'Fry'],
      answer: 1,
      explanation: 'Frogs hatch as aquatic gill-breathing tadpoles before developing legs and lungs.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'Which reptile is famous for color-shifting skin and independently swiveling eyes?',
      options: ['Chameleon', 'Tortoise', 'Crocodile', 'Python'],
      answer: 0,
      explanation: 'Chameleons move each eye independently and fire a long sticky tongue at insects.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'How many hearts does an Octopus possess?',
      options: ['1', '2', '3', '4'],
      answer: 2,
      explanation: 'An octopus has two branchial hearts pumping blood to its gills and one systemic heart.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'In which marine fish species does the male carry developing eggs inside a brood pouch?',
      options: ['Clownfish', 'Seahorse', 'Barracuda', 'Goldfish'],
      answer: 1,
      explanation: 'Female seahorses deposit eggs into the male\'s front brood pouch until birth.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'Which aquatic salamander retains feathery external gills throughout adulthood and can regenerate limbs?',
      options: ['Common Toad', 'Axolotl', 'Caecilian', 'Bullfrog'],
      answer: 1,
      explanation: 'Axolotls exhibit neoteny and possess extraordinary tissue and limb regeneration.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'Why are Clownfish unharmed by the stinging tentacles of sea anemones?',
      options: [
        'They have a protective mucus coating',
        'They swim too fast to be touched',
        'Anemones have no stingers',
        'They wear hard shells',
      ],
      answer: 0,
      explanation: 'A specialized mucus layer prevents sea anemone nematocysts from firing on clownfish.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'Which legless amphibian lives underground in moist tropical soil and resembles a worm?',
      options: ['Gharial', 'Caecilian', 'Gecko', 'Skink'],
      answer: 1,
      explanation: 'Caecilians are burrowing, limbless amphibians with ringed skin folds.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'What special sense helps Sharks locate hidden prey buried beneath ocean sand?',
      options: ['Bioelectric electroreception', 'Color vision only', 'Ultraviolet glowing', 'Wings'],
      answer: 0,
      explanation: 'Ampullae of Lorenzini on a shark\'s snout detect tiny electrical impulses from prey muscles.',
    ),
    QuizQuestion(
      category: 'Aquatic & Reptiles',
      question: 'How does a Python primarily subdue its prey?',
      options: ['Venomous fangs', 'Constriction', 'Electric shock', 'Ink cloud'],
      answer: 1,
      explanation: 'Pythons are non-venomous snakes that coil around and constrict prey.',
    ),
  ];

  List<QuizQuestion> getQuestionsForCategory(String categoryId, {int count = 10}) {
    final rng = Random();
    List<QuizQuestion> pool;
    if (categoryId == 'All Nature') {
      pool = List<QuizQuestion>.from(_bank);
    } else {
      pool = _bank.where((q) => q.category == categoryId).toList();
    }
    pool.shuffle(rng);
    return pool.take(min(count, pool.length)).toList();
  }

  CollectionReference<Map<String, dynamic>>? _resultsCollection() {
    if (Firebase.apps.isEmpty) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('quiz_results');
  }

  Future<bool> saveQuizResult({
    required String category,
    required int score,
    required int totalQuestions,
  }) async {
    final col = _resultsCollection();
    final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    if (col == null || user == null) return false;

    final percentage = totalQuestions > 0 ? (score / totalQuestions) * 100.0 : 0.0;

    try {
      await col.add({
        'uid': user.uid,
        'category': category,
        'score': score,
        'totalQuestions': totalQuestions,
        'percentage': double.parse(percentage.toStringAsFixed(1)),
        'createdAt': FieldValue.serverTimestamp(),
        'completedAtIso': DateTime.now().toIso8601String(),
      });

      await NotificationService.instance.addNotification(
        title: 'Quiz Completed: $category',
        message: 'You scored $score / $totalQuestions (${percentage.toStringAsFixed(0)}%).',
        type: 'quiz',
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? quizResultsStream({int limit = 50}) {
    final col = _resultsCollection();
    if (col == null) return null;
    return col.orderBy('createdAt', descending: true).limit(limit).snapshots();
  }

  Future<void> deleteQuizResult(String docId) async {
    final col = _resultsCollection();
    if (col == null) return;
    await col.doc(docId).delete();
  }
}
