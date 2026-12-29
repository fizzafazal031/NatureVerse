/// Shared input validation helpers for forms across Auth and Notes.
class AppValidators {
  AppValidators._();

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Please enter your email';
    if (!_emailRegex.hasMatch(text)) return 'Please enter a valid email';
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter password';
    if (value.length < 6) return 'Minimum 6 characters required';
    return null;
  }

  static String? validateNoteTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Title is required';
    if (text.length < 2) return 'Title must be at least 2 characters';
    if (text.length > 50) return 'Title cannot exceed 50 characters';
    return null;
  }

  static String? validateNoteDescription(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Description is required';
    if (text.length < 5) return 'Description must be at least 5 characters';
    if (text.length > 500) return 'Description cannot exceed 500 characters';
    return null;
  }
}
