import 'dart:io';

import 'package:flutter/foundation.dart';

import '../services/detection_history_service.dart';
import '../services/nature_ai_service.dart';

typedef DetectDiseaseFn = Future<DiseaseDetectionResult> Function(
  File imageFile,
);

typedef SaveDiseaseHistoryFn = Future<HistorySaveResult> Function({
  required String status,
  required bool isHealthy,
  required String diseaseName,
  required String plantName,
  required String scientificName,
  required double confidence,
  required String symptoms,
  required String causes,
  required String treatment,
  required String prevention,
  required String imagePath,
  required String modelUsed,
});

/// ViewModel managing state and AI leaf disease detection flow for DiseaseDetectionScreen.
class DiseaseDetectionViewModel extends ChangeNotifier {
  final DetectDiseaseFn _detectFn;
  final SaveDiseaseHistoryFn _saveHistoryFn;

  DiseaseDetectionViewModel({
    DetectDiseaseFn? detectFn,
    SaveDiseaseHistoryFn? saveHistoryFn,
  })  : _detectFn = detectFn ?? NatureAiService.instance.detectPlantDisease,
        _saveHistoryFn = saveHistoryFn ??
            DetectionHistoryService.instance.saveDiseaseDetection;

  File? _selectedImage;
  bool _isAnalyzing = false;
  DiseaseDetectionResult? _detectionResult;
  String? _errorMessage;
  bool _savedToHistory = false;

  File? get selectedImage => _selectedImage;
  bool get isAnalyzing => _isAnalyzing;
  DiseaseDetectionResult? get detectionResult => _detectionResult;
  String? get errorMessage => _errorMessage;
  bool get savedToHistory => _savedToHistory;

  void setSelectedImage(File file) {
    _selectedImage = file;
    _detectionResult = null;
    _errorMessage = null;
    _savedToHistory = false;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> analyzeImage() async {
    if (_selectedImage == null || _isAnalyzing) return;

    _isAnalyzing = true;
    _errorMessage = null;
    _savedToHistory = false;
    notifyListeners();

    try {
      final result = await _detectFn(_selectedImage!);
      var saved = false;

      if (result.isDetected) {
        try {
          final saveResult = await _saveHistoryFn(
            status: result.status,
            isHealthy: result.isHealthy,
            diseaseName: result.diseaseName,
            plantName: result.plantName,
            scientificName: result.scientificName,
            confidence: result.confidence,
            symptoms: result.symptoms,
            causes: result.causes,
            treatment: result.treatment,
            prevention: result.prevention,
            imagePath: _selectedImage!.path,
            modelUsed: result.modelUsed,
          );
          saved = saveResult.savedToFirestore;
        } catch (_) {
          // Disease analysis succeeded even if Firestore history write fails offline.
        }
      }

      _detectionResult = result;
      _savedToHistory = saved;
    } on AiServiceException catch (e) {
      _detectionResult = null;
      _errorMessage = e.message;
    } catch (_) {
      _detectionResult = null;
      _errorMessage =
          'Could not analyze this leaf image. Please check your internet connection and try again.';
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }
}
