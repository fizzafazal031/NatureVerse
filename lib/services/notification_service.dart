import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:nature_verse/utils/theme_provider.dart';

/// Stores per-user notifications in `users/{uid}/notifications` so each user
/// sees their own scan alerts, quiz milestones, security updates, and nature tips.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  CollectionReference<Map<String, dynamic>>? _collection() {
    if (Firebase.apps.isEmpty) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('notifications');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? notificationsStream({int limit = 40}) {
    final col = _collection();
    if (col == null) return null;
    return col.orderBy('createdAt', descending: true).limit(limit).snapshots();
  }

  Stream<int> unreadCountStream() {
    final col = _collection();
    if (col == null) {
      return Stream<int>.value(0);
    }
    return col.where('isRead', isEqualTo: false).snapshots().map((snap) => snap.docs.length);
  }

  Future<void> addNotification({
    required String title,
    required String message,
    required String type, // 'identification' | 'disease' | 'quiz' | 'security' | 'tip'
    bool bypassSetting = false,
  }) async {
    if (!bypassSetting && !AppSettings.notifications.value) return;
    final col = _collection();
    final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    if (col == null || user == null) return;

    try {
      await col.add({
        'uid': user.uid,
        'title': title,
        'message': message,
        'type': type,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'createdAtIso': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // Never block main flow if offline
    }
  }

  Future<void> ensureStarterNotifications() async {
    if (!AppSettings.notifications.value) return;
    final col = _collection();
    final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    if (col == null || user == null) return;

    try {
      final existing = await col.limit(1).get();
      if (existing.docs.isNotEmpty) return;

      await col.add({
        'uid': user.uid,
        'title': 'Welcome to NatureVerse',
        'message': 'Use Image Scanner, Plant Disease Detection, and Quizzes — your activity alerts will appear here.',
        'type': 'tip',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'createdAtIso': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> markAsRead(String docId) async {
    final col = _collection();
    if (col == null) return;
    await col.doc(docId).update({'isRead': true});
  }

  Future<void> markAllAsRead() async {
    final col = _collection();
    if (col == null) return;
    final unread = await col.where('isRead', isEqualTo: false).get();
    if (unread.docs.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> deleteNotification(String docId) async {
    final col = _collection();
    if (col == null) return;
    await col.doc(docId).delete();
  }

  Future<void> clearAll() async {
    final col = _collection();
    if (col == null) return;
    final all = await col.get();
    if (all.docs.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in all.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
