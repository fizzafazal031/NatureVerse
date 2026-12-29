class AiServiceException implements Exception {
  final String message;
  final int? statusCode;

  AiServiceException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class PredictionCandidate {
  final String label;
  final String? scientificName;
  final double confidence;

  PredictionCandidate({
    required this.label,
    this.scientificName,
    required this.confidence,
  });

  factory PredictionCandidate.fromJson(Map<String, dynamic> json) {
    return PredictionCandidate(
      label: (json['label'] ?? '').toString(),
      scientificName: json['scientific_name']?.toString(),
      confidence: normalizeConfidenceValue(json['confidence']),
    );
  }
}

double normalizeConfidenceValue(dynamic raw) {
  if (raw == null) return 0.0;
  final parsed = raw is num
      ? raw.toDouble()
      : double.tryParse(raw.toString().replaceAll('%', '').trim());
  if (parsed == null || parsed.isNaN || parsed.isInfinite) return 0.0;
  final pct = (parsed > 0 && parsed <= 1.0) ? parsed * 100.0 : parsed;
  return double.parse(pct.clamp(0.0, 100.0).toStringAsFixed(1));
}

class NatureIdentificationResult {
  final String status; // 'identified' | 'unsupported' | 'unclear' | 'low_quality'
  final String message;
  final String domain; // 'plant' | 'animal' | ''
  final String commonName;
  final String scientificName;
  final String category;
  final double confidence;
  final String characteristics;
  final String habitat;
  final Map<String, String> details;
  final List<PredictionCandidate> topPredictions;
  final String modelUsed;

  NatureIdentificationResult({
    required this.status,
    required this.message,
    required this.domain,
    required this.commonName,
    required this.scientificName,
    required this.category,
    required this.confidence,
    required this.characteristics,
    required this.habitat,
    required this.details,
    required this.topPredictions,
    required this.modelUsed,
  });

  bool get isIdentified => status == 'identified';

  factory NatureIdentificationResult.fromJson(Map<String, dynamic> json) {
    final rawDetails = json['details'];
    final detailsMap = <String, String>{};
    if (rawDetails is Map) {
      rawDetails.forEach((key, value) {
        if (value != null && value.toString().trim().isNotEmpty) {
          detailsMap[key.toString()] = value.toString().trim();
        }
      });
    }

    final rawTop = json['top_predictions'];
    final topList = <PredictionCandidate>[];
    if (rawTop is List) {
      for (final item in rawTop) {
        if (item is Map<String, dynamic>) {
          topList.add(PredictionCandidate.fromJson(item));
        } else if (item is Map) {
          topList.add(
            PredictionCandidate.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return NatureIdentificationResult(
      status: (json['status'] ?? 'unclear').toString().trim().toLowerCase(),
      message: (json['message'] ?? '').toString().trim(),
      domain: (json['domain'] ?? '').toString().trim().toLowerCase(),
      commonName: (json['common_name'] ?? 'Unknown').toString().trim(),
      scientificName: (json['scientific_name'] ?? '').toString().trim(),
      category: (json['category'] ?? '').toString().trim(),
      confidence: normalizeConfidenceValue(json['confidence']),
      characteristics: (json['characteristics'] ?? '').toString().trim(),
      habitat: (json['habitat'] ?? '').toString().trim(),
      details: detailsMap,
      topPredictions: topList,
      modelUsed: (json['model_used'] ?? '').toString().trim(),
    );
  }
}

class DiseaseDetectionResult {
  final String status; // 'detected' | 'unsupported' | 'unclear' | 'low_quality'
  final String message;
  final bool isHealthy;
  final String diseaseName;
  final String plantName;
  final String scientificName;
  final double confidence;
  final String symptoms;
  final String causes;
  final String treatment;
  final String prevention;
  final List<PredictionCandidate> topPredictions;
  final String modelUsed;

  DiseaseDetectionResult({
    required this.status,
    required this.message,
    required this.isHealthy,
    required this.diseaseName,
    required this.plantName,
    required this.scientificName,
    required this.confidence,
    required this.symptoms,
    required this.causes,
    required this.treatment,
    required this.prevention,
    required this.topPredictions,
    required this.modelUsed,
  });

  bool get isDetected => status == 'detected';

  factory DiseaseDetectionResult.fromJson(Map<String, dynamic> json) {
    final rawTop = json['top_predictions'];
    final topList = <PredictionCandidate>[];
    if (rawTop is List) {
      for (final item in rawTop) {
        if (item is Map<String, dynamic>) {
          topList.add(PredictionCandidate.fromJson(item));
        } else if (item is Map) {
          topList.add(
            PredictionCandidate.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return DiseaseDetectionResult(
      status: (json['status'] ?? 'unclear').toString().trim().toLowerCase(),
      message: (json['message'] ?? '').toString().trim(),
      isHealthy: json['is_healthy'] == true,
      diseaseName: (json['disease_name'] ?? 'Unknown').toString().trim(),
      plantName: (json['plant_name'] ?? 'Unknown Plant').toString().trim(),
      scientificName: (json['scientific_name'] ?? '').toString().trim(),
      confidence: normalizeConfidenceValue(json['confidence']),
      symptoms: (json['symptoms'] ?? '').toString().trim(),
      causes: (json['causes'] ?? '').toString().trim(),
      treatment: (json['treatment'] ?? '').toString().trim(),
      prevention: (json['prevention'] ?? '').toString().trim(),
      topPredictions: topList,
      modelUsed: (json['model_used'] ?? '').toString().trim(),
    );
  }
}
