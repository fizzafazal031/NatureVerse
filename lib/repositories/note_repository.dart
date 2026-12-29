import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:nature_verse/services/notes_service.dart';

/// Data access repository encapsulating user note persistence and error mapping.
class NoteRepository {
  NoteRepository({NotesService? notesService})
      : _notesService = notesService ?? NotesService.instance;

  final NotesService _notesService;

  User? get currentUser => _notesService.currentUser;

  Stream<QuerySnapshot<Map<String, dynamic>>>? notesStream() =>
      _notesService.notesStream();

  Future<NoteSaveStatus> saveNote({
    String? noteId,
    required String title,
    required String description,
    required String category,
  }) {
    return _notesService.saveNote(
      noteId: noteId,
      title: title,
      description: description,
      category: category,
    );
  }

  Future<bool> deleteNote(String noteId) => _notesService.deleteNote(noteId);

  String mapError(Object? error, {String? fallback}) =>
      _notesService.mapFirebaseError(
        error,
        fallback: fallback ?? 'Unable to load notes. Please try again.',
      );
}
