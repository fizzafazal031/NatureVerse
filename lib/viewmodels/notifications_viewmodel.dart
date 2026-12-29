import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../services/notification_service.dart';

/// ViewModel exposing per-user notification stream and mark-read/delete actions.
class NotificationsViewModel extends ChangeNotifier {
  final NotificationService _notificationService;

  NotificationsViewModel({NotificationService? notificationService})
      : _notificationService =
            notificationService ?? NotificationService.instance;

  bool get hasSignedInUser =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;

  Stream<QuerySnapshot<Map<String, dynamic>>>? get notificationsStream =>
      _notificationService.notificationsStream();

  Future<void> init() {
    return _notificationService.ensureStarterNotifications();
  }

  Future<void> markAllAsRead() {
    return _notificationService.markAllAsRead();
  }

  Future<void> clearAll() {
    return _notificationService.clearAll();
  }

  Future<void> markAsRead(String docId) {
    return _notificationService.markAsRead(docId);
  }

  Future<void> deleteNotification(String docId) {
    return _notificationService.deleteNotification(docId);
  }
}
