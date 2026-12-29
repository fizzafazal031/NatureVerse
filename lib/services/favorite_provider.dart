import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoriteProvider extends ChangeNotifier {
  static final FavoriteProvider instance = FavoriteProvider();
  static const String _keyPrefix = 'natureverse_favorites_';

  List<Map<String, dynamic>> _favorites = [];
  String? _activeUid;
  bool _isLoading = false;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _firestoreSub;

  List<Map<String, dynamic>> get favorites => List.unmodifiable(_favorites);
  bool get isLoading => _isLoading;

  Future<void> loadFavorites() async {
    if (Firebase.apps.isEmpty) {
      return;
    }

    _authSub ??= FirebaseAuth.instance.authStateChanges().listen((user) {
      _handleUserChanged(user);
    });

    await _handleUserChanged(FirebaseAuth.instance.currentUser);
  }

  Future<void> _handleUserChanged(User? user) async {
    if (user == null) {
      _activeUid = null;
      await _firestoreSub?.cancel();
      _firestoreSub = null;
      _favorites = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    if (_activeUid == user.uid && _firestoreSub != null) {
      return;
    }

    _activeUid = user.uid;
    _isLoading = true;
    notifyListeners();

    await _loadLocalCache(user.uid);

    await _firestoreSub?.cancel();
    final collection = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites');

    _firestoreSub = collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
      (snapshot) async {
        if (_activeUid != user.uid) return;

        final remoteItems = snapshot.docs.map((doc) {
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = (data['id'] ?? doc.id).toString();
          data.remove('createdAt');
          data.remove('updatedAt');
          return data;
        }).toList();

        if (!snapshot.metadata.isFromCache || remoteItems.isNotEmpty) {
          _favorites = remoteItems;
          await _saveLocalCache(user.uid);
        }
        _isLoading = false;
        notifyListeners();
      },
      onError: (_) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> _loadLocalCache(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getStringList('$_keyPrefix$uid') ?? [];
    _favorites = savedData
        .map((item) => Map<String, dynamic>.from(jsonDecode(item)))
        .toList();
    notifyListeners();
  }

  Future<void> _saveLocalCache(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      '$_keyPrefix$uid',
      _favorites.map((item) => jsonEncode(item)).toList(),
    );
  }

  bool isFavorite(String id) {
    return _favorites.any((item) => item['id'] == id);
  }

  Future<bool> toggleFavorite(Map<String, dynamic> item) async {
    final id = (item['id'] ?? '').toString();
    if (id.isEmpty) return false;

    final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    if (user == null) {
      return false;
    }

    final currentlyFav = isFavorite(id);
    final sanitizedItem = _sanitizeForStorage(item, user.uid);

    if (currentlyFav) {
      _favorites.removeWhere((element) => element['id'] == id);
    } else {
      _favorites.insert(0, sanitizedItem);
    }
    notifyListeners();

    await _saveLocalCache(user.uid);

    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites')
        .doc(id);

    try {
      if (currentlyFav) {
        await docRef.delete();
      } else {
        await docRef.set({
          ...sanitizedItem,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  Map<String, dynamic> _sanitizeForStorage(Map<String, dynamic> item, String uid) {
    final rawDetails = item['details'];
    final details = rawDetails is Map ? Map<String, dynamic>.from(rawDetails) : <String, dynamic>{};
    return {
      'uid': uid,
      'id': (item['id'] ?? '').toString(),
      'name': (item['name'] ?? '').toString(),
      'scientificName': (item['scientificName'] ?? '').toString(),
      'type': (item['type'] ?? '').toString(),
      'image': (item['image'] ?? '').toString(),
      'description': (item['description'] ?? '').toString(),
      'details': details,
    };
  }
}
