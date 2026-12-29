import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../services/notes_service.dart';

/// ViewModel for listing, filtering, searching, and deleting notes on NotesScreen.
class NotesViewModel extends ChangeNotifier {
  final NotesService _notesService;

  NotesViewModel({NotesService? notesService})
      : _notesService = notesService ?? NotesService.instance;

  static const List<String> noteCategories = [
    'All',
    'Plants',
    'Animals',
    'Plant Diseases',
    'Animal Diseases',
    'Identification',
    'General Nature',
  ];

  String _selectedCategory = 'All';
  String _searchText = '';
  Timer? _searchDebounce;

  String get selectedCategory => _selectedCategory;
  String get searchText => _searchText;
  List<String> get categories => noteCategories;
  bool get isSignedIn => _notesService.currentUser != null;
  Stream<QuerySnapshot<Map<String, dynamic>>>? get notesStream =>
      _notesService.notesStream();

  void selectCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void handleSearch(String value) {
    _searchDebounce?.cancel();
    // Notify immediately so clear-icon visibility updates, then debounce filter text.
    notifyListeners();

    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      _searchText = value.trim().toLowerCase();
      notifyListeners();
    });
  }

  void setSearchTextImmediate(String value) {
    _searchDebounce?.cancel();
    _searchText = value.trim().toLowerCase();
    notifyListeners();
  }

  bool matchesFilter(Map<String, dynamic> note) {
    final category = (note['category'] ?? '').toString();
    final title = (note['title'] ?? '').toString().toLowerCase();
    final description = (note['description'] ?? '').toString().toLowerCase();

    final matchesCategory =
        _selectedCategory == 'All' || category == _selectedCategory;
    final matchesSearch = _searchText.isEmpty ||
        title.contains(_searchText) ||
        description.contains(_searchText);
    return matchesCategory && matchesSearch;
  }

  String getErrorMessage(Object? error) =>
      _notesService.mapFirebaseError(error);

  Future<String?> deleteNote(String noteId) async {
    if (!isSignedIn) {
      return 'Please login again.';
    }
    try {
      await _notesService.deleteNote(noteId);
      return null;
    } catch (e) {
      return _notesService.mapFirebaseError(
        e,
        fallback: 'Unable to delete note.',
      );
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}

class NoteSaveOutcome {
  final bool success;
  final String message;

  const NoteSaveOutcome({required this.success, required this.message});
}

/// ViewModel for creating or editing a note on AddNoteScreen.
class AddNoteViewModel extends ChangeNotifier {
  final NotesService _notesService;

  AddNoteViewModel({NotesService? notesService})
      : _notesService = notesService ?? NotesService.instance;

  static const List<String> noteCategories = [
    'Plants',
    'Animals',
    'Plant Diseases',
    'Animal Diseases',
    'Identification',
    'General Nature',
  ];

  String? _selectedCategory;
  bool _isSaving = false;

  String? get selectedCategory => _selectedCategory;
  bool get isSaving => _isSaving;
  List<String> get categories => noteCategories;

  void initFromNoteData(Map<String, dynamic>? noteData) {
    final category = noteData?['category']?.toString();
    if (category != null && noteCategories.contains(category)) {
      _selectedCategory = category;
    }
  }

  void setCategory(String? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  String? validateTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Title is required';
    if (text.length < 2) return 'Title must be at least 2 characters';
    if (text.length > 50) return 'Title cannot exceed 50 characters';
    return null;
  }

  String? validateDescription(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Description is required';
    if (text.length < 5) return 'Description must be at least 5 characters';
    if (text.length > 500) return 'Description cannot exceed 500 characters';
    return null;
  }

  Future<NoteSaveOutcome> saveNote({
    String? noteId,
    required String title,
    required String description,
  }) async {
    if (_selectedCategory == null) {
      return const NoteSaveOutcome(
        success: false,
        message: 'Please select a category',
      );
    }

    if (_notesService.currentUser == null) {
      return const NoteSaveOutcome(
        success: false,
        message: 'Please login first.',
      );
    }

    _isSaving = true;
    notifyListeners();

    try {
      final status = await _notesService.saveNote(
        noteId: noteId,
        title: title,
        description: description,
        category: _selectedCategory!,
      );

      switch (status) {
        case NoteSaveStatus.saved:
          return const NoteSaveOutcome(
            success: true,
            message: 'Note saved successfully!',
          );
        case NoteSaveStatus.updated:
          return const NoteSaveOutcome(
            success: true,
            message: 'Note updated successfully!',
          );
        case NoteSaveStatus.duplicateTitle:
          return const NoteSaveOutcome(
            success: false,
            message: 'A note with this title already exists!',
          );
        case NoteSaveStatus.unauthenticated:
          return const NoteSaveOutcome(
            success: false,
            message: 'Please login first.',
          );
      }
    } catch (e) {
      return NoteSaveOutcome(
        success: false,
        message: _notesService.mapFirebaseError(
          e,
          fallback: 'Unable to save your note. Please try again.',
        ),
      );
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
