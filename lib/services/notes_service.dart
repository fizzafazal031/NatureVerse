import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Outcome of creating or updating a note in Firestore.
enum NoteSaveStatus {
  saved,
  updated,
  duplicateTitle,
  unauthenticated,
}

/// Service encapsulating Firebase Auth + Firestore CRUD for user notes.
class NotesService {
  NotesService._internal();

  static final NotesService instance = NotesService._internal();

  User? get currentUser =>
      Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;

  CollectionReference<Map<String, dynamic>>? _userNotesCollection() {
    final user = currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('notes');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? notesStream() {
    final collection = _userNotesCollection();
    if (collection == null) return null;
    return collection.orderBy('createdAt', descending: true).snapshots();
  }

  Future<NoteSaveStatus> saveNote({
    String? noteId,
    required String title,
    required String description,
    required String category,
  }) async {
    final collection = _userNotesCollection();
    if (collection == null) {
      return NoteSaveStatus.unauthenticated;
    }

    final cleanTitle = title.trim();
    final titleLowercase = cleanTitle.toLowerCase();

    final duplicate = await collection
        .where('titleLowercase', isEqualTo: titleLowercase)
        .get();

    final duplicateExists = duplicate.docs.any((doc) => doc.id != noteId);
    if (duplicateExists) {
      return NoteSaveStatus.duplicateTitle;
    }

    final isEditing = noteId != null;
    final noteData = <String, dynamic>{
      'title': cleanTitle,
      'titleLowercase': titleLowercase,
      'description': description.trim(),
      'category': category,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (isEditing) {
      await collection.doc(noteId).update(noteData);
      return NoteSaveStatus.updated;
    } else {
      noteData['createdAt'] = FieldValue.serverTimestamp();
      await collection.add(noteData);
      return NoteSaveStatus.saved;
    }
  }

  Future<bool> deleteNote(String noteId) async {
    final collection = _userNotesCollection();
    if (collection == null) return false;
    await collection.doc(noteId).delete();
    return true;
  }

  String mapFirebaseError(
    Object? error, {
    String fallback = 'Unable to load notes. Please try again.',
  }) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to access these notes.';
        case 'unavailable':
        case 'network-request-failed':
          return 'Please check your internet connection.';
        case 'unauthenticated':
          return 'Please login again.';
        case 'deadline-exceeded':
          return 'Request timed out. Please try again.';
        case 'not-found':
          return 'The requested note was not found.';
        default:
          return fallback;
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
