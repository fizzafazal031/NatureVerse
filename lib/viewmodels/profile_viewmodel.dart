import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:nature_verse/services/auth_service.dart';
import 'package:nature_verse/services/detection_history_service.dart';

typedef LoadProfileFn = Future<Map<String, String>> Function();
typedef UpdateProfileFn = Future<void> Function({
  String? fullName,
  String? profileImageBase64,
  bool clearProfileImage,
});
typedef CompressImageBytesFn = Future<String?> Function(Uint8List rawBytes);

/// ViewModel managing user profile state, name updates, and cross-device
/// Firestore Base64 profile image persistence.
class ProfileViewModel extends ChangeNotifier {
  final AuthService? _injectedAuthService;
  final LoadProfileFn? _loadProfileFn;
  final UpdateProfileFn? _updateProfileFn;
  final CompressImageBytesFn _compressBytesFn;

  ProfileViewModel({
    AuthService? authService,
    LoadProfileFn? loadProfileFn,
    UpdateProfileFn? updateProfileFn,
    CompressImageBytesFn? compressBytesFn,
  })  : _injectedAuthService = authService,
        _loadProfileFn = loadProfileFn,
        _updateProfileFn = updateProfileFn,
        _compressBytesFn = compressBytesFn ??
            DetectionHistoryService.instance.compressBytesToBase64;

  AuthService? get _auth =>
      _injectedAuthService ?? (Firebase.apps.isNotEmpty ? AuthService() : null);

  String _userName = 'NatureVerse User';
  String _userEmail = 'user@example.com';
  String? _profileImageBase64;
  Uint8List? _profileImageBytes;
  bool _isLoading = false;
  bool _isUpdating = false;
  bool _isUpdatingImage = false;

  String get userName => _userName;
  String get userEmail => _userEmail;
  String? get profileImageBase64 => _profileImageBase64;
  Uint8List? get profileImageBytes => _profileImageBytes;
  bool get hasProfileImage =>
      _profileImageBytes != null && _profileImageBytes!.isNotEmpty;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  bool get isUpdatingImage => _isUpdatingImage;

  void _applyProfileImageBase64(String? rawBase64) {
    final trimmed = rawBase64?.trim() ?? '';
    if (trimmed.isEmpty) {
      _profileImageBase64 = null;
      _profileImageBytes = null;
      return;
    }
    final decoded =
        DetectionHistoryService.instance.decodeThumbnailBytes(trimmed);
    if (decoded == null || decoded.isEmpty) {
      _profileImageBase64 = null;
      _profileImageBytes = null;
      return;
    }
    _profileImageBase64 = trimmed;
    _profileImageBytes = decoded;
  }

  Future<void> loadProfile() async {
    final loader = _loadProfileFn ?? _auth?.loadUserProfile;
    if (loader == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final profile = await loader();
      _userName = profile['name'] ?? _userName;
      _userEmail = profile['email'] ?? _userEmail;
      _applyProfileImageBase64(profile['profileImageBase64']);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateName(String updatedName) async {
    final trimmed = updatedName.trim();
    if (trimmed.isEmpty) return;

    _isUpdating = true;
    notifyListeners();

    try {
      final updater = _updateProfileFn ?? _auth?.updateUserProfile;
      if (updater != null) {
        try {
          await updater(fullName: trimmed);
        } catch (_) {}
      }
      _userName = trimmed;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }

  /// Compresses [file], converts it to Firestore-safe Base64, and persists it
  /// on `users/{uid}` so it syncs across logouts and devices. Returns `null` on
  /// success or a user-friendly error message on failure.
  Future<String?> updateProfileImageFile(File file) async {
    try {
      if (!await file.exists()) {
        return 'Selected image file could not be found.';
      }
      final bytes = await file.readAsBytes();
      return await updateProfileImageBytes(bytes);
    } catch (_) {
      return 'Could not read the selected image. Please try again.';
    }
  }

  Future<String?> updateProfileImageBytes(Uint8List rawBytes) async {
    if (rawBytes.isEmpty) {
      return 'Selected image is empty. Please choose another photo.';
    }

    _isUpdatingImage = true;
    notifyListeners();

    try {
      final base64Str = await _compressBytesFn(rawBytes);
      if (base64Str == null || base64Str.trim().isEmpty) {
        return 'Could not process this image. Please choose another photo.';
      }

      final updater = _updateProfileFn ?? _auth?.updateUserProfile;
      if (updater == null) {
        return 'Please login to save your profile photo.';
      }

      await updater(profileImageBase64: base64Str);
      _applyProfileImageBase64(base64Str);
      return null;
    } catch (_) {
      return 'Could not save profile photo. Please check your connection and try again.';
    } finally {
      _isUpdatingImage = false;
      notifyListeners();
    }
  }

  Future<String?> removeProfileImage() async {
    _isUpdatingImage = true;
    notifyListeners();

    try {
      final updater = _updateProfileFn ?? _auth?.updateUserProfile;
      if (updater == null) {
        return 'Please login to update your profile photo.';
      }

      await updater(clearProfileImage: true);
      _profileImageBase64 = null;
      _profileImageBytes = null;
      return null;
    } catch (_) {
      return 'Could not remove profile photo. Please try again.';
    } finally {
      _isUpdatingImage = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _auth?.logout();
  }
}
