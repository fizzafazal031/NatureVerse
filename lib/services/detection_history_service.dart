import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import 'notification_service.dart';

class HistorySaveResult {
  final bool savedToFirestore;
  final bool hasThumbnail;

  const HistorySaveResult({
    required this.savedToFirestore,
    this.hasThumbnail = false,
  });
}

/// Top-level helper executed inside an Isolate so JPEG resizing and Base64
/// encoding never block the Flutter UI thread.
String? _compressAndEncodeBase64(Uint8List rawBytes) {
  if (rawBytes.isEmpty) return null;

  img.Image? decoded;
  try {
    decoded = img.decodeImage(rawBytes);
  } catch (_) {
    return null;
  }
  if (decoded == null) return null;

  final oriented = img.bakeOrientation(decoded);

  // Target Firestore-safe Base64 budget (< 480 KB Base64 ensures total doc << 1 MiB).
  const int maxBase64Chars = 480000;
  const List<List<int>> attempts = [
    [360, 72],
    [280, 65],
    [220, 58],
    [160, 48],
    [120, 40],
  ];

  for (final cfg in attempts) {
    final maxDim = cfg[0];
    final quality = cfg[1];

    img.Image resized = oriented;
    if (oriented.width > maxDim || oriented.height > maxDim) {
      resized = oriented.width >= oriented.height
          ? img.copyResize(oriented, width: maxDim, interpolation: img.Interpolation.linear)
          : img.copyResize(oriented, height: maxDim, interpolation: img.Interpolation.linear);
    }

    final jpgBytes = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
    final b64 = base64Encode(jpgBytes);
    if (b64.length <= maxBase64Chars) {
      return b64;
    }
  }

  return null;
}

/// Persists AI identification and plant disease detection results under
/// `users/{uid}/detection_history` on the free Firebase Spark plan using
/// compressed Base64 thumbnails (`thumbnailBase64`) stored directly in Firestore.
class DetectionHistoryService {
  DetectionHistoryService._();

  static final DetectionHistoryService instance = DetectionHistoryService._();

  /// Conservative document payload cap safely below Firestore's 1 MiB (1,048,576 byte) limit.
  static const int safeDocumentByteBudget = 900 * 1024;

  CollectionReference<Map<String, dynamic>>? _userHistoryCollection() {
    if (Firebase.apps.isEmpty) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('detection_history');
  }

  /// Compresses and resizes [rawBytes] into a compact JPEG Base64 string.
  Future<String?> compressBytesToBase64(Uint8List rawBytes) async {
    try {
      return await Isolate.run(() => _compressAndEncodeBase64(rawBytes));
    } catch (_) {
      return _compressAndEncodeBase64(rawBytes);
    }
  }

  Future<String?> _createThumbnailBase64FromFile(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) return null;
      final rawBytes = await file.readAsBytes();
      return await compressBytesToBase64(rawBytes);
    } catch (_) {
      return null;
    }
  }

  /// Safely decodes a Base64 thumbnail string (with or without a data-URI prefix).
  /// Returns `null` for missing, empty, or invalid Base64 payloads.
  Uint8List? decodeThumbnailBytes(dynamic rawBase64) {
    if (rawBase64 == null) return null;
    var text = rawBase64.toString().trim();
    if (text.isEmpty) return null;

    final commaIndex = text.indexOf(',');
    if (text.startsWith('data:') && commaIndex != -1) {
      text = text.substring(commaIndex + 1).trim();
    }
    text = text.replaceAll(RegExp(r'\s+'), '');
    if (text.isEmpty) return null;

    try {
      final bytes = base64Decode(text);
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  /// Builds the history thumbnail widget, prioritizing `thumbnailBase64` from
  /// Firestore for cross-device permanence, with safe local file and icon fallbacks.
  Widget buildHistoryImage(
    Map<String, dynamic> data,
    String type, {
    required double width,
    required double height,
    double radius = 10,
  }) {
    final placeholder = Container(
      width: width,
      height: height,
      color: Colors.green.shade50,
      child: Icon(
        type == 'disease_detection' ? Icons.health_and_safety : Icons.eco,
        color: const Color(0xFF347A45),
        size: width > 100 ? 64 : 32,
      ),
    );

    final bytes = decodeThumbnailBytes(data['thumbnailBase64']);
    if (bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.memory(
          bytes,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => placeholder,
        ),
      );
    }

    final localPath = (data['imagePath'] ?? '').toString().trim();
    if (localPath.isNotEmpty) {
      final localFile = File(localPath);
      if (localFile.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.file(
            localFile,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          ),
        );
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: placeholder,
    );
  }

  Map<String, dynamic> _enforceDocumentBudget(Map<String, dynamic> doc) {
    final encodedLen = utf8.encode(jsonEncode(doc)).length;
    if (encodedLen <= safeDocumentByteBudget) {
      return doc;
    }
    // If unusually large text + Base64 exceeds safe budget, drop thumbnail so record still saves.
    final trimmed = Map<String, dynamic>.from(doc);
    trimmed.remove('thumbnailBase64');
    return trimmed;
  }

  Future<HistorySaveResult> saveIdentification({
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
  }) async {
    final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    final collection = _userHistoryCollection();
    if (user == null || collection == null) {
      return const HistorySaveResult(savedToFirestore: false);
    }

    final thumbnailBase64 = await _createThumbnailBase64FromFile(imagePath);

    final payload = _enforceDocumentBudget({
      'uid': user.uid,
      'type': 'identification',
      'status': status,
      'domain': domain,
      'commonName': commonName,
      'scientificName': scientificName,
      'category': category,
      'confidence': confidence,
      'characteristics': characteristics,
      'habitat': habitat,
      'details': details,
      'imagePath': imagePath,
      'imageName': _extractFileName(imagePath),
      'thumbnailBase64': ?thumbnailBase64,
      'modelUsed': modelUsed,
      'userNotes': '',
      'detectedAtIso': DateTime.now().toIso8601String(),
    });

    await collection.add({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await NotificationService.instance.addNotification(
      title: 'Species Identified: $commonName',
      message: '$category • Confidence ${confidence.toStringAsFixed(1)}%',
      type: 'identification',
    );

    return HistorySaveResult(
      savedToFirestore: true,
      hasThumbnail: payload.containsKey('thumbnailBase64'),
    );
  }

  Future<HistorySaveResult> saveDiseaseDetection({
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
  }) async {
    final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    final collection = _userHistoryCollection();
    if (user == null || collection == null) {
      return const HistorySaveResult(savedToFirestore: false);
    }

    final thumbnailBase64 = await _createThumbnailBase64FromFile(imagePath);

    final payload = _enforceDocumentBudget({
      'uid': user.uid,
      'type': 'disease_detection',
      'status': status,
      'isHealthy': isHealthy,
      'diseaseName': diseaseName,
      'plantName': plantName,
      'scientificName': scientificName,
      'confidence': confidence,
      'symptoms': symptoms,
      'causes': causes,
      'treatment': treatment,
      'prevention': prevention,
      'imagePath': imagePath,
      'imageName': _extractFileName(imagePath),
      'thumbnailBase64': ?thumbnailBase64,
      'modelUsed': modelUsed,
      'userNotes': '',
      'detectedAtIso': DateTime.now().toIso8601String(),
    });

    await collection.add({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await NotificationService.instance.addNotification(
      title: isHealthy ? 'Healthy Plant Scan: $plantName' : 'Disease Alert: $diseaseName',
      message: isHealthy
          ? 'Your $plantName leaf looks healthy (${confidence.toStringAsFixed(1)}% confidence).'
          : 'Detected on $plantName (${confidence.toStringAsFixed(1)}%). Open Scan History for treatment tips.',
      type: 'disease',
    );

    return HistorySaveResult(
      savedToFirestore: true,
      hasThumbnail: payload.containsKey('thumbnailBase64'),
    );
  }

  Future<void> updateHistoryItem({
    required String docId,
    required String title,
    required String notes,
    required String type,
  }) async {
    final collection = _userHistoryCollection();
    if (collection == null) return;

    final updates = <String, dynamic>{
      'userNotes': notes.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (title.trim().isNotEmpty) {
      if (type == 'disease_detection') {
        updates['diseaseName'] = title.trim();
      } else {
        updates['commonName'] = title.trim();
      }
    }
    await collection.doc(docId).update(updates);
  }

  Future<void> deleteHistoryItem(String docId) async {
    final collection = _userHistoryCollection();
    if (collection == null) return;
    await collection.doc(docId).delete();
  }

  String _extractFileName(String path) {
    final parts = path.split(RegExp(r'[/\\]'));
    return parts.isEmpty ? path : parts.last;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? historyStream({int limit = 50}) {
    final collection = _userHistoryCollection();
    if (collection == null) return null;
    return collection
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots();
  }
}
