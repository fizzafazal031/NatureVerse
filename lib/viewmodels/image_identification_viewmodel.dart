import 'dart:io';

import 'package:flutter/foundation.dart';

import '../services/detection_history_service.dart';
import '../services/nature_ai_service.dart';

typedef IdentifyNatureFn = Future<NatureIdentificationResult> Function(
  File imageFile,
);

typedef SaveIdentificationFn = Future<HistorySaveResult> Function({
  required String status,
  required String domain,
  required String commonName,
  required String scientificName,
  required String category,
  required double confidence,
  required String characteristics,
  required String habitat,
  required Map<String, String> details,
  required String imagePath,
  required String modelUsed,
});

/// ViewModel managing state and AI identification flow for ImageIdentificationScreen.
class ImageIdentificationViewModel extends ChangeNotifier {
  final IdentifyNatureFn _identifyFn;
  final SaveIdentificationFn _saveHistoryFn;

  ImageIdentificationViewModel({
    IdentifyNatureFn? identifyFn,
    SaveIdentificationFn? saveHistoryFn,
  })  : _identifyFn = identifyFn ?? NatureAiService.instance.identifyNature,
        _saveHistoryFn =
            saveHistoryFn ?? DetectionHistoryService.instance.saveIdentification;

  File? _selectedImage;
  bool _isIdentifying = false;
  NatureIdentificationResult? _identificationResult;
  String? _errorMessage;
  bool _savedToHistory = false;

  File? get selectedImage => _selectedImage;
  bool get isIdentifying => _isIdentifying;
  NatureIdentificationResult? get identificationResult => _identificationResult;
  String? get errorMessage => _errorMessage;
  bool get savedToHistory => _savedToHistory;

  void setSelectedImage(File file) {
    _selectedImage = file;
    _identificationResult = null;
    _errorMessage = null;
    _savedToHistory = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> identifyImage() async {
    if (_selectedImage == null || _isIdentifying) return;

    _isIdentifying = true;
    _errorMessage = null;
    _savedToHistory = false;
    notifyListeners();

    try {
      final result = await _identifyFn(_selectedImage!);
      var saved = false;

      if (result.isIdentified) {
        try {
          final saveResult = await _saveHistoryFn(
            status: result.status,
            domain: result.domain,
            commonName: result.commonName,
            scientificName: result.scientificName,
            category: result.category,
            confidence: result.confidence,
            characteristics: result.characteristics,
            habitat: result.habitat,
            details: result.details,
            imagePath: _selectedImage!.path,
            modelUsed: result.modelUsed,
          );
          saved = saveResult.savedToFirestore;
        } catch (_) {
          // Identification succeeded even if Firestore history write fails offline.
        }
      }

      _identificationResult = result;
      _savedToHistory = saved;
    } on AiServiceException catch (e) {
      _identificationResult = null;
      _errorMessage = e.message;
    } catch (_) {
      _identificationResult = null;
      _errorMessage =
          'Could not complete identification. Please check your internet connection and try again.';
    } finally {
      _isIdentifying = false;
      notifyListeners();
    }
  }
}
