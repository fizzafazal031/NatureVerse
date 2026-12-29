
import 'package:flutter/material.dart';

import 'package:nature_verse/services/app_localizations.dart';
import 'package:nature_verse/services/auth_service.dart';
import 'package:nature_verse/services/catalog_firestore_service.dart';
import 'package:nature_verse/services/notification_service.dart';
import 'package:nature_verse/utils/theme_provider.dart';
import 'package:nature_verse/views/animals/animals_screen.dart';
import 'package:nature_verse/views/auth/onboarding_screen.dart';
import 'package:nature_verse/views/diseases/disease_detection_screen.dart';
import 'package:nature_verse/views/home/explore_screen.dart';
import 'package:nature_verse/views/home/favorites_screen.dart';
import 'package:nature_verse/views/home/notifications_screen.dart';
import 'package:nature_verse/views/home/profile_screen.dart';
import 'package:nature_verse/views/home/quiz_screen.dart';
import 'package:nature_verse/views/home/settings_screen.dart';
import 'package:nature_verse/views/identification/image_identification_screen.dart';
import 'package:nature_verse/views/notes/notes_screen.dart';
import 'package:nature_verse/views/plants/plants_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    CatalogFirestoreService.instance.ensureCatalogSynced();
    NotificationService.instance.ensureStarterNotifications();
  }

  void navigateTo(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  void openScreen(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  // FIREBASE LOGOUT FUNCTION
  Future<void> logout() async {
    Navigator.pop(context);

    try {
      await AuthService().logout();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const OnboardingScreen(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logout failed. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppSettings.language,
      builder: (context, _, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('NatureVerse'),
            backgroundColor: const Color(0xFF347A45),
            foregroundColor: Colors.white,
            actions: [
              StreamBuilder<int>(
                stream: NotificationService.instance.unreadCountStream(),
                builder: (context, snapshot) {
                  final unread = snapshot.data ?? 0;
                  return IconButton(
                    onPressed: () {
                      openScreen(const NotificationsScreen());
                    },
                    icon: unread > 0
                        ? Badge(
                            label: Text('$unread'),
                            child: const Icon(Icons.notifications_none),
                          )
                        : const Icon(Icons.notifications_none),
                  );
                },
              ),
            ],
          ),

          drawer: Drawer(
            child: ListView(
              children: [
                const DrawerHeader(
                  decoration: BoxDecoration(
                    color: Color(0xFF347A45),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.eco,
                        color: Colors.white,
                        size: 45,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Welcome to NatureVerse',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Explore the world of nature',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                ListTile(
                  leading: const Icon(Icons.home),
                  title: Text(AppStrings.tr('home')),
                  onTap: () {
                    Navigator.pop(context);
                    navigateTo(0);
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(AppStrings.tr('profile')),
                  onTap: () {
                    Navigator.pop(context);
                    openScreen(const ProfileScreen());
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.favorite),
                  title: Text(AppStrings.tr('favorites')),
                  onTap: () {
                    Navigator.pop(context);
                    openScreen(const FavoritesScreen());
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.settings),
                  title: Text(AppStrings.tr('settings')),
                  onTap: () {
                    Navigator.pop(context);
                    openScreen(const SettingsScreen());
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(AppStrings.tr('logout')),
                  onTap: logout,
                ),
              ],
            ),
          ),

          body: IndexedStack(
            index: selectedIndex,
            children: [
              homeContent(),
              const ExploreScreen(),
              const NotesScreen(),
            ],
          ),

          bottomNavigationBar: BottomNavigationBar(
            currentIndex: selectedIndex,
            onTap: navigateTo,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: const Color(0xFF347A45),
            unselectedItemColor: Colors.grey,
            backgroundColor: Theme.of(context).cardColor,
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.home),
                label: AppStrings.tr('home'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.explore),
                label: AppStrings.tr('explore'),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.note_alt),
                label: AppStrings.tr('notes'),
              ),
            ],
          ),
        );
      },
    );
  }

  // HOME SCREEN
  Widget homeContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.tr('welcome_title'),
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            AppStrings.tr('welcome_subtitle'),
            style: TextStyle(
              fontSize: 15,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),

          const SizedBox(height: 25),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr('discover_nature'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  AppStrings.tr('discover_desc'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          Text(
            AppStrings.tr('explore_nature'),
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.1,
            children: [
              featureCard(
                Icons.local_florist,
                AppStrings.tr('explore_plants'),
                Colors.green,
                    () => openScreen(const PlantsScreen()),
              ),

              featureCard(
                Icons.pets,
                AppStrings.tr('explore_animals'),
                Colors.orange,
                    () => openScreen(const AnimalsScreen()),
              ),

              featureCard(
                Icons.quiz,
                AppStrings.tr('interactive_quizzes'),
                Colors.purple,
                    () => openScreen(const QuizScreen()),
              ),

              featureCard(
                Icons.camera_alt,
                AppStrings.tr('image_scanner'),
                Colors.blue,
                    () => openScreen(
                  const ImageIdentificationScreen(),
                ),
              ),

              featureCard(
                Icons.health_and_safety,
                AppStrings.tr('disease_detection'),
                Colors.red,
                    () => openScreen(
                  const DiseaseDetectionScreen(),
                ),
              ),

              featureCard(
                Icons.favorite,
                AppStrings.tr('favorites'),
                Colors.pink,
                    () => openScreen(const FavoritesScreen()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // EXPLORE SCREEN
  Widget exploreContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Explore Nature 🌍',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Discover different categories of the natural world.',
          ),

          const SizedBox(height: 20),

          featureCard(
            Icons.local_florist,
            'Plants',
            Colors.green,
                () => openScreen(const PlantsScreen()),
          ),

          featureCard(
            Icons.pets,
            'Animals',
            Colors.orange,
                () => openScreen(const AnimalsScreen()),
          ),

          featureCard(
            Icons.camera_alt,
            'Image Identification',
            Colors.blue,
                () => openScreen(
              const ImageIdentificationScreen(),
            ),
          ),

          featureCard(
            Icons.health_and_safety,
            'Plant Disease Detection',
            Colors.red,
                () => openScreen(
              const DiseaseDetectionScreen(),
            ),
          ),
        ],
      ),
    );
  }

  // REUSABLE FEATURE CARD
  Widget featureCard(
      IconData icon,
      String title,
      Color color,
      VoidCallback onTap,
      ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Card(
        elevation: 3,
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 145,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 35,
                  color: color,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
