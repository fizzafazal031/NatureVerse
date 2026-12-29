import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import '../models/ai_models.dart';
export '../models/ai_models.dart';

class _PreparedImagePayload {
  final bool qualityOk;
  final String? qualityIssue;
  final String base64Jpeg;

  const _PreparedImagePayload({
    required this.qualityOk,
    this.qualityIssue,
    this.base64Jpeg = '',
  });
}

/// Top-level isolate worker that validates image dimensions/contrast, fixes EXIF
/// orientation, downsizes large images to <=1024px, and encodes clean JPEG Base64
/// for fast Gemini Vision upload without blocking the Flutter UI thread.
_PreparedImagePayload _prepareImageForGemini(Uint8List rawBytes) {
  if (rawBytes.isEmpty) {
    return const _PreparedImagePayload(
      qualityOk: false,
      qualityIssue: 'Selected image file is empty. Please choose another photo.',
    );
  }

  img.Image? decoded;
  try {
    decoded = img.decodeImage(rawBytes);
  } catch (_) {
    return const _PreparedImagePayload(
      qualityOk: false,
      qualityIssue: 'Could not read this image format. Please choose a valid JPG or PNG photo.',
    );
  }

  if (decoded == null) {
    return const _PreparedImagePayload(
      qualityOk: false,
      qualityIssue: 'Could not decode this image file. Please select another photo.',
    );
  }

  final oriented = img.bakeOrientation(decoded);
  if (oriented.width < 48 || oriented.height < 48) {
    return const _PreparedImagePayload(
      qualityOk: false,
      qualityIssue: 'Image resolution is too small for reliable AI analysis. Please take a closer, clearer photo.',
    );
  }

  // Check for pure-blank / lens-covered solid frames using sparse grid sampling.
  const int sampleGrid = 16;
  double sumLuma = 0.0;
  double sumSqLuma = 0.0;
  const int totalSamples = sampleGrid * sampleGrid;
  for (int gy = 0; gy < sampleGrid; gy++) {
    final py = ((gy + 0.5) * oriented.height / sampleGrid).floor().clamp(0, oriented.height - 1);
    for (int gx = 0; gx < sampleGrid; gx++) {
      final px = ((gx + 0.5) * oriented.width / sampleGrid).floor().clamp(0, oriented.width - 1);
      final pixel = oriented.getPixel(px, py);
      final luma = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
      sumLuma += luma;
      sumSqLuma += luma * luma;
    }
  }
  final meanLuma = sumLuma / totalSamples;
  final variance = (sumSqLuma / totalSamples) - (meanLuma * meanLuma);
  if (variance < 12.0) {
    return const _PreparedImagePayload(
      qualityOk: false,
      qualityIssue: 'The photo looks blank or lacks visible detail. Please take a clear photo in good lighting.',
    );
  }
  if (meanLuma < 14.0) {
    return const _PreparedImagePayload(
      qualityOk: false,
      qualityIssue: 'The image is too dark to analyze. Please retake the photo in brighter lighting.',
    );
  }

  const int maxDimension = 1024;
  img.Image resized = oriented;
  if (oriented.width > maxDimension || oriented.height > maxDimension) {
    resized = oriented.width >= oriented.height
        ? img.copyResize(oriented, width: maxDimension, interpolation: img.Interpolation.linear)
        : img.copyResize(oriented, height: maxDimension, interpolation: img.Interpolation.linear);
  }

  final jpgBytes = Uint8List.fromList(img.encodeJpg(resized, quality: 85));
  return _PreparedImagePayload(
    qualityOk: true,
    base64Jpeg: base64Encode(jpgBytes),
  );
}

/// NatureVerse AI service powered directly by Google Gemini Vision REST API
/// configured via `.env` (`GEMINI_API_KEY`).
class NatureAiService {
  NatureAiService._([
    http.Client? httpClient,
    this._apiKeyOverride,
    this._modelOverride,
  ]) : _client = httpClient ?? http.Client();

  static final NatureAiService instance = NatureAiService._();

  @visibleForTesting
  factory NatureAiService.withClient({
    required http.Client httpClient,
    String? apiKeyOverride,
    String? modelOverride,
  }) {
    return NatureAiService._(httpClient, apiKeyOverride, modelOverride);
  }

  static const String _compileTimeApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _compileTimeModel = String.fromEnvironment('GEMINI_MODEL');
  static const String _placeholderKey = 'YOUR_GEMINI_API_KEY_HERE';
  static const String _geminiApiBase = 'https://generativelanguage.googleapis.com/v1beta';

  static const List<String> _fallbackModels = [
    'gemini-2.5-flash',
    'gemini-flash-latest',
    'gemini-2.0-flash',
    'gemini-2.5-flash-lite',
    'gemini-3.5-flash',
  ];

  final http.Client _client;
  final String? _apiKeyOverride;
  final String? _modelOverride;
  String? _cachedWorkingModel;

  Future<void> _ensureDotEnvLoaded() async {
    if (_apiKeyOverride != null) return;
    if (!dotenv.isInitialized) {
      try {
        await dotenv.load(fileName: '.env');
      } catch (_) {
        // Ignore here; _resolveApiKey will produce a clear setup error if empty.
      }
    }
  }

  Future<String> _resolveApiKey() async {
    await _ensureDotEnvLoaded();

    final candidates = <String>[
      if (_apiKeyOverride != null) _apiKeyOverride,
      if (dotenv.isInitialized) (dotenv.env['GEMINI_API_KEY'] ?? ''),
      _compileTimeApiKey,
    ];

    for (final raw in candidates) {
      final cleaned = raw.trim().replaceAll('"', '').replaceAll("'", '');
      if (cleaned.isNotEmpty &&
          cleaned != _placeholderKey &&
          !cleaned.toUpperCase().contains('YOUR_')) {
        return cleaned;
      }
    }

    throw AiServiceException(
      'Gemini API key is not set. Open the .env file in your project root, '
      'add GEMINI_API_KEY=your_actual_key, and rebuild or restart the app.',
    );
  }

  List<String> _candidateModels() {
    final ordered = <String>[];
    void addModel(String? m) {
      final cleaned = (m ?? '').trim().replaceFirst(RegExp(r'^models/'), '');
      if (cleaned.isNotEmpty && !ordered.contains(cleaned)) {
        ordered.add(cleaned);
      }
    }

    addModel(_modelOverride);
    addModel(_cachedWorkingModel);
    if (dotenv.isInitialized) {
      addModel(dotenv.env['GEMINI_MODEL']);
    }
    addModel(_compileTimeModel);
    for (final m in _fallbackModels) {
      addModel(m);
    }
    return ordered;
  }

  Future<String?> _discoverFlashModel(String apiKey) async {
    try {
      final uri = Uri.parse('$_geminiApiBase/models');
      final response = await _client
          .get(uri, headers: {'x-goog-api-key': apiKey})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final models = decoded['models'];
      if (models is! List) return null;

      for (final item in models) {
        if (item is! Map) continue;
        final name = (item['name'] ?? '').toString().replaceFirst('models/', '');
        final methods = item['supportedGenerationMethods'];
        final supportsGen = methods is List && methods.contains('generateContent');
        if (supportsGen && name.contains('gemini') && name.contains('flash')) {
          return name;
        }
      }
      for (final item in models) {
        if (item is! Map) continue;
        final name = (item['name'] ?? '').toString().replaceFirst('models/', '');
        final methods = item['supportedGenerationMethods'];
        final supportsGen = methods is List && methods.contains('generateContent');
        if (supportsGen && name.contains('gemini')) {
          return name;
        }
      }
    } catch (_) {
      // Discovery is best-effort only.
    }
    return null;
  }

  Future<NatureIdentificationResult> identifyNature(File imageFile) async {
    if (!await imageFile.exists()) {
      throw AiServiceException('Selected image file no longer exists. Please pick another image.');
    }

    final rawBytes = await imageFile.readAsBytes();
    final prepared = await _prepareInIsolate(rawBytes);
    if (!prepared.qualityOk) {
      return NatureIdentificationResult(
        status: 'low_quality',
        message: prepared.qualityIssue ?? 'The selected photo is too unclear to identify.',
        domain: '',
        commonName: '',
        scientificName: '',
        category: '',
        confidence: 0.0,
        characteristics: '',
        habitat: '',
        details: const {},
        topPredictions: const [],
        modelUsed: 'image-quality-validator',
      );
    }

    final responsePayload = await _callGeminiJson(
      prompt: _buildIdentificationPrompt(),
      base64Jpeg: prepared.base64Jpeg,
    );

    final parsed = Map<String, dynamic>.from(responsePayload.json);
    if ((parsed['model_used'] ?? '').toString().trim().isEmpty) {
      parsed['model_used'] = 'gemini/${responsePayload.modelUsed}';
    }

    final rawStatus = (parsed['status'] ?? '').toString().trim().toLowerCase();
    if (rawStatus.isEmpty) {
      parsed['status'] = (parsed['domain'] ?? '').toString().isNotEmpty ? 'identified' : 'unclear';
    }

    return NatureIdentificationResult.fromJson(parsed);
  }

  Future<DiseaseDetectionResult> detectPlantDisease(File imageFile) async {
    if (!await imageFile.exists()) {
      throw AiServiceException('Selected image file no longer exists. Please pick another image.');
    }

    final rawBytes = await imageFile.readAsBytes();
    final prepared = await _prepareInIsolate(rawBytes);
    if (!prepared.qualityOk) {
      return DiseaseDetectionResult(
        status: 'low_quality',
        message: prepared.qualityIssue ?? 'The selected leaf photo is too unclear to analyze.',
        isHealthy: false,
        diseaseName: '',
        plantName: '',
        scientificName: '',
        confidence: 0.0,
        symptoms: '',
        causes: '',
        treatment: '',
        prevention: '',
        topPredictions: const [],
        modelUsed: 'image-quality-validator',
      );
    }

    final responsePayload = await _callGeminiJson(
      prompt: _buildDiseasePrompt(),
      base64Jpeg: prepared.base64Jpeg,
    );

    final parsed = Map<String, dynamic>.from(responsePayload.json);
    if ((parsed['model_used'] ?? '').toString().trim().isEmpty) {
      parsed['model_used'] = 'gemini/${responsePayload.modelUsed}';
    }

    final rawStatus = (parsed['status'] ?? '').toString().trim().toLowerCase();
    if (rawStatus.isEmpty) {
      parsed['status'] = (parsed['disease_name'] ?? '').toString().isNotEmpty ? 'detected' : 'unclear';
    }

    return DiseaseDetectionResult.fromJson(parsed);
  }

  Future<_PreparedImagePayload> _prepareInIsolate(Uint8List rawBytes) async {
    try {
      return await Isolate.run(() => _prepareImageForGemini(rawBytes));
    } catch (_) {
      return _prepareImageForGemini(rawBytes);
    }
  }

  Future<({Map<String, dynamic> json, String modelUsed})> _callGeminiJson({
    required String prompt,
    required String base64Jpeg,
  }) async {
    final apiKey = await _resolveApiKey();
    final candidates = _candidateModels();
    var triedDiscovery = false;
    var index = 0;

    while (index < candidates.length) {
      final model = candidates[index];
      final uri = Uri.parse('$_geminiApiBase/models/$model:generateContent');

      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inlineData': {
                  'mimeType': 'image/jpeg',
                  'data': base64Jpeg,
                },
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.2,
          'responseMimeType': 'application/json',
        },
      });

      http.Response response;
      try {
        response = await _client
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': apiKey,
              },
              body: body,
            )
            .timeout(const Duration(seconds: 45));
      } on SocketException {
        throw AiServiceException(
          'No internet connection. Please connect to Wi-Fi or mobile data so NatureVerse can run Gemini AI analysis.',
        );
      } on TimeoutException {
        throw AiServiceException(
          'Gemini AI request timed out. Please check your connection and try again.',
        );
      } on http.ClientException {
        throw AiServiceException(
          'Network error while contacting Gemini AI. Please try again.',
        );
      } on HttpException {
        throw AiServiceException(
          'HTTP communication error while contacting Gemini AI.',
        );
      }

      if (response.statusCode == 404) {
        if (index == candidates.length - 1 && !triedDiscovery) {
          triedDiscovery = true;
          final discovered = await _discoverFlashModel(apiKey);
          if (discovered != null && !candidates.contains(discovered)) {
            candidates.add(discovered);
          }
        }
        index++;
        continue;
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _mapGeminiHttpError(response);
      }

      final extracted = _extractJsonFromGeminiResponse(response.body);
      _cachedWorkingModel = model;
      return (json: extracted, modelUsed: model);
    }

    throw AiServiceException(
      'None of the Gemini models were available for your API key. '
      'Optionally set GEMINI_MODEL in your .env file to an enabled model name.',
      statusCode: 404,
    );
  }

  AiServiceException _mapGeminiHttpError(http.Response response) {
    var apiMessage = '';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is Map) {
        apiMessage = (decoded['error']['message'] ?? '').toString().trim();
      }
    } catch (_) {}

    final low = apiMessage.toLowerCase();
    if (response.statusCode == 400 &&
        (low.contains('api key') || low.contains('api_key') || low.contains('invalid'))) {
      return AiServiceException(
        'Invalid Gemini API key. Please double-check GEMINI_API_KEY in your .env file.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      return AiServiceException(
        'Gemini API key was rejected or lacks permission. Please verify GEMINI_API_KEY in your .env file.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode == 429) {
      return AiServiceException(
        'Gemini API rate limit reached. Please wait a few seconds and try again.',
        statusCode: response.statusCode,
      );
    }

    return AiServiceException(
      apiMessage.isNotEmpty
          ? 'Gemini AI error (HTTP ${response.statusCode}): $apiMessage'
          : 'Gemini AI analysis failed (HTTP ${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  Map<String, dynamic> _extractJsonFromGeminiResponse(String rawBody) {
    dynamic outer;
    try {
      outer = jsonDecode(rawBody);
    } catch (_) {
      throw AiServiceException('Received an unreadable response from Gemini AI.');
    }

    if (outer is! Map) {
      throw AiServiceException('Unexpected response structure from Gemini AI.');
    }

    final candidates = outer['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      final blockReason = outer['promptFeedback'] is Map
          ? (outer['promptFeedback']['blockReason'] ?? '').toString()
          : '';
      if (blockReason.isNotEmpty) {
        throw AiServiceException('Image could not be processed ($blockReason). Try another photo.');
      }
      throw AiServiceException('Gemini AI did not return a prediction. Please try again.');
    }

    final first = candidates.first;
    final content = first is Map ? first['content'] : null;
    final parts = content is Map ? content['parts'] : null;

    final textBuffer = StringBuffer();
    if (parts is List) {
      for (final part in parts) {
        if (part is Map && part['text'] != null) {
          textBuffer.write(part['text'].toString());
        }
      }
    }

    var text = textBuffer.toString().trim();
    if (text.isEmpty) {
      throw AiServiceException('Gemini AI returned an empty response. Please try a clearer image.');
    }

    // Strip markdown code fences if the model wrapped its JSON output.
    final fenceMatch = RegExp(r'^```(?:json)?\s*([\s\S]*?)\s*```$', caseSensitive: false).firstMatch(text);
    if (fenceMatch != null) {
      text = fenceMatch.group(1)!.trim();
    } else {
      final firstBrace = text.indexOf('{');
      final lastBrace = text.lastIndexOf('}');
      if (firstBrace != -1 && lastBrace > firstBrace) {
        text = text.substring(firstBrace, lastBrace + 1);
      }
    }

    try {
      final parsed = jsonDecode(text);
      if (parsed is Map<String, dynamic>) return parsed;
      if (parsed is Map) return Map<String, dynamic>.from(parsed);
    } catch (_) {}

    throw AiServiceException('Gemini AI returned invalid JSON data. Please try again.');
  }

  static String _buildIdentificationPrompt() {
    return '''
You are the botanist and zoologist AI engine inside the NatureVerse mobile app.
Analyze the provided image carefully and identify the biological species shown (plants, trees, flowers, cacti/succulents, fruits, vegetables, mammals, birds, reptiles, amphibians, fish, aquatic life, insects, or arachnids).

Return ONLY a single valid JSON object matching this exact schema (no markdown or extra text):
{
  "status": "identified" | "unsupported" | "unclear" | "low_quality",
  "message": "Short helpful summary message for the user.",
  "domain": "plant" | "animal" | "",
  "common_name": "Common English name (or empty string if not identified)",
  "scientific_name": "Binomial scientific name if applicable (e.g. Rosa rubiginosa)",
  "category": "e.g. Flowering Plants, Indoor Plants, Medicinal Plants, Trees, Fruit Plants, Vegetable Plants, Cactus & Succulents, Wild Animals, Pet Animals, Farm Animals, Birds, Reptiles, Amphibians, Insects, Fish, Aquatic Animals",
  "confidence": 0.0,
  "characteristics": "2-3 concise sentences describing visible key traits.",
  "habitat": "Typical natural habitat or growing region.",
  "details": {
    "Key1": "Value1",
    "Key2": "Value2"
  },
  "top_predictions": [
    {"label": "Top species", "scientific_name": "Scientific name", "confidence": 0.0}
  ]
}

Rules:
- "confidence" MUST be a percentage number between 0 and 100 (e.g. 92.5). Never fabricate 100% if uncertain.
- If the image does NOT show a real plant or non-human animal (e.g., it shows a car, furniture, electronics, human selfie/portrait, blank wall, screenshot, or text document), set "status": "unsupported", "domain": "", empty species fields, and explain politely in "message".
- If the photo is extremely blurry, out-of-focus, or too dark/occluded to tell what species it is, set "status": "low_quality" or "unclear" with helpful retake guidance in "message".
- For "details", include 3-5 useful biological attributes:
  - For plants: "Kingdom": "Plantae", "Sunlight", "Watering", "Soil Type", "Benefits / Uses".
  - For animals: "Kingdom": "Animalia", "Diet", "Lifespan", "Conservation Status", "Behavior".
''';
  }

  static String _buildDiseasePrompt() {
    return '''
You are the plant pathology AI engine inside the NatureVerse mobile app.
Analyze the provided image carefully to determine whether it is a plant leaf / plant foliage and diagnose whether it is healthy or affected by a plant disease or pest injury.

Return ONLY a single valid JSON object matching this exact schema (no markdown or extra text):
{
  "status": "detected" | "unsupported" | "unclear" | "low_quality",
  "message": "Short helpful summary message for the user.",
  "is_healthy": true | false,
  "disease_name": "Specific disease/pest name (e.g. Tomato Early Blight) OR 'Healthy Leaf' if healthy, or empty string if unsupported/unclear",
  "plant_name": "Host plant common name (e.g. Tomato, Apple, Corn, Potato, Grape, Rose)",
  "scientific_name": "Host plant scientific name if recognizable",
  "confidence": 0.0,
  "symptoms": "Visible leaf symptoms observed in this photo (or healthy leaf traits if healthy).",
  "causes": "Likely pathogen, fungus, bacteria, virus, pest, or environmental factor (or 'No disease detected' if healthy).",
  "treatment": "Practical, safe treatment steps for a grower (or 'No treatment required' + basic care if healthy).",
  "prevention": "Preventive gardening/agricultural tips.",
  "top_predictions": [
    {"label": "Candidate condition", "scientific_name": "Host plant", "confidence": 0.0}
  ]
}

Rules:
- "confidence" MUST be a percentage number between 0 and 100 (e.g. 91.0).
- Support BOTH healthy leaves ("status": "detected", "is_healthy": true, "disease_name": "Healthy Leaf") AND diseased/pest-damaged leaves ("status": "detected", "is_healthy": false).
- If the image is NOT a plant leaf or plant foliage (for example, an animal, human face, vehicle, building, indoor furniture, text screenshot), set "status": "unsupported", "is_healthy": false, empty disease fields, and explain in "message" to upload a plant leaf photo.
- If the leaf photo is too blurry, dark, distant, or ambiguous to diagnose reliably, set "status": "low_quality" or "unclear" and give practical photography guidance in "message".
''';
  }
}
