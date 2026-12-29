import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a user's saved field note in Firestore.
class NoteItem {
  final String id;
  final String title;
  final String description;
  final String category;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const NoteItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.createdAt,
    this.updatedAt,
  });

  factory NoteItem.fromMap(String id, Map<String, dynamic> data) {
    return NoteItem(
      id: id,
      title: (data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      category: (data['category'] ?? 'General').toString(),
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'category': category,
    };
  }
}
