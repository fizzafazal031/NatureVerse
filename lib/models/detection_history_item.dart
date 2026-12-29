import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a persisted AI scan (species identification or plant disease scan).
class DetectionHistoryItem {
  final String id;
  final String type; // 'identification' | 'disease_detection'
  final String status;
  final bool isHealthy;
  final String domain;
  final String commonName;
  final String diseaseName;
  final String plantName;
  final String scientificName;
  final String category;
  final double confidence;
  final String characteristics;
  final String habitat;
  final String symptoms;
  final String causes;
  final String treatment;
  final String prevention;
  final String imagePath;
  final String thumbnailBase64;
  final String modelUsed;
  final String userNotes;
  final String detectedAtIso;
  final DateTime? createdAt;
  final Map<String, dynamic> rawData;

  const DetectionHistoryItem({
    required this.id,
    required this.type,
    required this.status,
    required this.isHealthy,
    required this.domain,
    required this.commonName,
    required this.diseaseName,
    required this.plantName,
    required this.scientificName,
    required this.category,
    required this.confidence,
    required this.characteristics,
    required this.habitat,
    required this.symptoms,
    required this.causes,
    required this.treatment,
    required this.prevention,
    required this.imagePath,
    required this.thumbnailBase64,
    required this.modelUsed,
    required this.userNotes,
    required this.detectedAtIso,
    required this.createdAt,
    required this.rawData,
  });

  bool get isDisease => type == 'disease_detection';

  String get displayTitle => isDisease ? diseaseName : commonName;

  String get displaySubtitle => isDisease ? plantName : scientificName;

  factory DetectionHistoryItem.fromMap(String id, Map<String, dynamic> data) {
    final createdRaw = data['createdAt'];
    DateTime? parsedCreated;
    if (createdRaw is Timestamp) {
      parsedCreated = createdRaw.toDate();
    } else if (createdRaw is DateTime) {
      parsedCreated = createdRaw;
    }

    final confRaw = data['confidence'];
    final conf = confRaw is num ? confRaw.toDouble() : double.tryParse('$confRaw') ?? 0.0;

    return DetectionHistoryItem(
      id: id,
      type: (data['type'] ?? 'identification').toString(),
      status: (data['status'] ?? '').toString(),
      isHealthy: data['isHealthy'] == true,
      domain: (data['domain'] ?? '').toString(),
      commonName: (data['commonName'] ?? 'Unknown').toString(),
      diseaseName: (data['diseaseName'] ?? 'Unknown Disease').toString(),
      plantName: (data['plantName'] ?? '').toString(),
      scientificName: (data['scientificName'] ?? '').toString(),
      category: (data['category'] ?? '').toString(),
      confidence: conf,
      characteristics: (data['characteristics'] ?? '').toString(),
      habitat: (data['habitat'] ?? '').toString(),
      symptoms: (data['symptoms'] ?? '').toString(),
      causes: (data['causes'] ?? '').toString(),
      treatment: (data['treatment'] ?? '').toString(),
      prevention: (data['prevention'] ?? '').toString(),
      imagePath: (data['imagePath'] ?? '').toString(),
      thumbnailBase64: (data['thumbnailBase64'] ?? '').toString(),
      modelUsed: (data['modelUsed'] ?? '').toString(),
      userNotes: (data['userNotes'] ?? '').toString(),
      detectedAtIso: (data['detectedAtIso'] ?? '').toString(),
      createdAt: parsedCreated,
      rawData: Map<String, dynamic>.from(data),
    );
  }
}
