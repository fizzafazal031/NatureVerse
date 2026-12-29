import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:nature_verse/repositories/data/animal_data.dart';
import 'package:nature_verse/repositories/data/plant_data.dart';

/// Reads the shared `plants` and `animals` collections from Cloud Firestore
/// (accessible to all users) with local bundled catalogs as instant fallback.
class CatalogFirestoreService {
  CatalogFirestoreService._();

  static final CatalogFirestoreService instance = CatalogFirestoreService._();

  List<Map<String, dynamic>>? _cachedPlants;
  List<Map<String, dynamic>>? _cachedAnimals;

  Future<void> ensureCatalogSynced({bool force = false}) async {
    if (Firebase.apps.isEmpty) return;
    if (!force && _cachedPlants != null && _cachedAnimals != null) return;

    try {
      final firestore = FirebaseFirestore.instance;
      final plantsSnap = await firestore.collection('plants').get();
      if (plantsSnap.docs.isNotEmpty) {
        _cachedPlants = plantsSnap.docs.map((d) => d.data()).toList();
      }
      final animalsSnap = await firestore.collection('animals').get();
      if (animalsSnap.docs.isNotEmpty) {
        _cachedAnimals = animalsSnap.docs.map((d) => d.data()).toList();
      }
    } catch (_) {
      // Keep using local bundled plantData/animalData if offline
    }
  }

  List<Map<String, dynamic>> getPlants() => _cachedPlants ?? plantData;
  List<Map<String, dynamic>> getAnimals() => _cachedAnimals ?? animalData;
}
