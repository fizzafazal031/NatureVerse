import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../services/detection_history_service.dart';

/// ViewModel managing user scan history filtering, updates, and deletions.
class DetectionHistoryViewModel extends ChangeNotifier {
  final DetectionHistoryService _historyService;

  DetectionHistoryViewModel({
    String initialFilter = 'all',
    DetectionHistoryService? historyService,
  })  : _filter = initialFilter,
        _historyService = historyService ?? DetectionHistoryService.instance;

  String _filter;

  String get filter => _filter;

  bool get hasSignedInUser =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;

  Stream<QuerySnapshot<Map<String, dynamic>>>? get historyStream =>
      _historyService.historyStream();

  void setFilter(String nextFilter) {
    if (_filter == nextFilter) return;
    _filter = nextFilter;
    notifyListeners();
  }

  Future<void> updateItem({
    required String docId,
    required String title,
    required String notes,
    required String type,
  }) {
    return _historyService.updateHistoryItem(
      docId: docId,
      title: title,
      notes: notes,
      type: type,
    );
  }

  Future<void> deleteItem(String docId) {
    return _historyService.deleteHistoryItem(docId);
  }
}
