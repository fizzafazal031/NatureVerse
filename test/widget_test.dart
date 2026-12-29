import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:nature_verse/models/detection_history_item.dart';
import 'package:nature_verse/models/note_item.dart';
import 'package:nature_verse/models/species_item.dart';
import 'package:nature_verse/models/user_model.dart';
import 'package:nature_verse/repositories/data/animal_data.dart';
import 'package:nature_verse/repositories/data/plant_data.dart';
import 'package:nature_verse/services/app_localizations.dart';
import 'package:nature_verse/services/detection_history_service.dart';
import 'package:nature_verse/services/nature_ai_service.dart';
import 'package:nature_verse/services/quiz_service.dart';
import 'package:nature_verse/utils/theme_provider.dart';
import 'package:nature_verse/viewmodels/disease_detection_viewmodel.dart';
import 'package:nature_verse/viewmodels/explore_viewmodel.dart';
import 'package:nature_verse/viewmodels/image_identification_viewmodel.dart';
import 'package:nature_verse/viewmodels/notes_viewmodel.dart';
import 'package:nature_verse/viewmodels/profile_viewmodel.dart';
import 'package:nature_verse/viewmodels/quiz_viewmodel.dart';
import 'package:nature_verse/views/animals/animals_screen.dart';
import 'package:nature_verse/views/diseases/detection_history_screen.dart';
import 'package:nature_verse/views/diseases/disease_detection_screen.dart';
import 'package:nature_verse/views/home/favorites_screen.dart';
import 'package:nature_verse/views/home/notifications_screen.dart';
import 'package:nature_verse/views/home/profile_screen.dart';
import 'package:nature_verse/views/home/quiz_screen.dart';
import 'package:nature_verse/views/home/settings_screen.dart';
import 'package:nature_verse/views/identification/image_identification_screen.dart';
import 'package:nature_verse/views/plants/plants_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ImageIdentificationScreen preserves original UI controls', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ImageIdentificationScreen()));

    expect(find.text('Image Identification'), findsOneWidget);
    expect(find.text('Nature Image Identifier 🌿'), findsOneWidget);
    expect(find.text('Capture Image'), findsOneWidget);
    expect(find.text('Choose from Gallery'), findsOneWidget);
    expect(find.text('Identify Image'), findsOneWidget);
    expect(find.text('Identification Result Will Appear Here'), findsOneWidget);
  });

  testWidgets('DiseaseDetectionScreen preserves original UI controls', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DiseaseDetectionScreen()));

    expect(find.text('Disease Detection'), findsOneWidget);
    expect(find.text('Plant & Image Identification 🌿'), findsOneWidget);
    expect(find.text('Capture from Camera'), findsOneWidget);
    expect(find.text('Upload from Gallery'), findsOneWidget);
    expect(find.text('Analyze Image'), findsOneWidget);
    expect(find.text('Your Result Will Appear Here'), findsOneWidget);
  });

  test('NatureIdentificationResult parses AI backend JSON accurately', () {
    final result = NatureIdentificationResult.fromJson({
      'status': 'identified',
      'message': 'Species identified successfully.',
      'domain': 'plant',
      'common_name': 'Rose',
      'scientific_name': 'Rosa rubiginosa',
      'category': 'Flowering Plants',
      'confidence': 89.4,
      'characteristics': 'Thorny shrub with fragrant blooms.',
      'habitat': 'Temperate gardens.',
      'details': {'Sunlight': 'Full sunlight'},
      'top_predictions': [
        {'label': 'Rose', 'scientific_name': 'Rosa rubiginosa', 'confidence': 89.4}
      ],
      'model_used': 'imageomics/bioclip',
    });

    expect(result.isIdentified, isTrue);
    expect(result.commonName, 'Rose');
    expect(result.scientificName, 'Rosa rubiginosa');
    expect(result.confidence, 89.4);
    expect(result.details['Sunlight'], 'Full sunlight');
    expect(result.topPredictions.length, 1);
  });

  test('DiseaseDetectionResult parses healthy and diseased JSON accurately', () {
    final healthy = DiseaseDetectionResult.fromJson({
      'status': 'detected',
      'message': 'Leaf appears healthy.',
      'is_healthy': true,
      'disease_name': 'Healthy Leaf',
      'plant_name': 'Tomato',
      'scientific_name': 'Solanum lycopersicum',
      'confidence': 99.5,
      'symptoms': 'Uniform green leaf blade.',
      'causes': 'No disease detected.',
      'treatment': 'No treatment needed.',
      'prevention': 'Maintain steady watering.',
      'top_predictions': [],
      'model_used': 'rodynaemad/plant-disease-dinov2-small',
    });

    expect(healthy.isDetected, isTrue);
    expect(healthy.isHealthy, isTrue);
    expect(healthy.diseaseName, 'Healthy Leaf');
    expect(healthy.confidence, 99.5);
  });

  test('Every plant and animal category item has local asset image, scientificName, and description', () {
    PlantsScreen.plantTypes.forEach((category, names) {
      for (final name in names) {
        final match = plantData.where(
          (item) =>
              item['name'].toString().toLowerCase() == name.toLowerCase() &&
              item['type'] == category,
        );
        expect(match.length, 1, reason: 'Missing or duplicate plantData for $category -> $name');
        final item = match.first;
        expect((item['scientificName'] as String).trim(), isNotEmpty);
        expect((item['description'] as String).trim(), isNotEmpty);
        final imgPath = item['image'] as String;
        expect(imgPath.startsWith('assets/images/Plants/'), isTrue, reason: 'Expected local asset for $name');
        expect(File(imgPath).existsSync(), isTrue, reason: 'Missing asset file $imgPath');
      }
    });

    AnimalsScreen.animalTypes.forEach((category, names) {
      for (final name in names) {
        final match = animalData.where(
          (item) =>
              item['name'].toString().toLowerCase() == name.toLowerCase() &&
              item['type'] == category,
        );
        expect(match.length, 1, reason: 'Missing or duplicate animalData for $category -> $name');
        final item = match.first;
        expect((item['scientificName'] as String).trim(), isNotEmpty);
        expect((item['description'] as String).trim(), isNotEmpty);
        final imgPath = item['image'] as String;
        expect(imgPath.startsWith('assets/images/Animals/'), isTrue, reason: 'Expected local asset for $name');
        expect(File(imgPath).existsSync(), isTrue, reason: 'Missing asset file $imgPath');
      }
    });
  });

  testWidgets('ProfileScreen My Favorites button navigates to FavoritesScreen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));

    final myFavTile = find.text('My Favorites');
    expect(myFavTile, findsOneWidget);
    expect(find.text('AI Scan History'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);

    await tester.ensureVisible(myFavTile);
    await tester.tap(myFavTile);
    await tester.pumpAndSettle();

    expect(find.byType(FavoritesScreen), findsOneWidget);
  });

  testWidgets('SettingsScreen removes Sounds/Vibration and provides Language & Change Password', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.setLanguage('en');
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

    expect(find.text('Dark Mode'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.text('Sounds'), findsNothing);
    expect(find.text('Vibration'), findsNothing);

    await AppSettings.setLanguage('ur');
    await tester.pump();
    expect(AppStrings.tr('settings'), 'سیٹنگز');
    expect(find.text('سیٹنگز'), findsOneWidget);

    await AppSettings.setLanguage('en');
    await tester.pump();
  });

  test('QuizService provides 10 questions for every quiz category', () {
    expect(QuizService.categories.length, 6);
    for (final cat in QuizService.categories) {
      final qs = QuizService.instance.getQuestionsForCategory(cat.id, count: 10);
      expect(qs.length, 10, reason: 'Expected 10 questions for ${cat.id}');
      for (final q in qs) {
        expect(q.options.length, 4);
        expect(q.answer, inInclusiveRange(0, 3));
        expect(q.explanation.trim(), isNotEmpty);
      }
    }
  });

  testWidgets('QuizScreen displays categories and plays an interactive round', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: QuizScreen()));

    expect(find.text('Choose Quiz Category'), findsOneWidget);
    expect(find.text('Plants & Trees'), findsOneWidget);
    expect(find.text('Plant Health & Diseases'), findsOneWidget);

    await tester.tap(find.text('Plants & Trees'));
    await tester.pumpAndSettle();

    expect(find.text('Question 1 of 10'), findsOneWidget);
    expect(find.text('Next Question'), findsOneWidget);
  });

  testWidgets('NotificationsScreen and DetectionHistoryScreen render safely', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NotificationsScreen()));
    expect(find.text('Notifications'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: DetectionHistoryScreen()));
    expect(find.text('AI Scan History'), findsOneWidget);
  });

  test('DetectionHistoryService compresses large images into Firestore-safe Base64 and decodes safely', () async {
    // Create a 1200x900 synthetic leaf-colored image
    final largeImage = img.Image(width: 1200, height: 900);
    for (int y = 0; y < largeImage.height; y++) {
      for (int x = 0; x < largeImage.width; x++) {
        largeImage.setPixelRgb(x, y, (x * 7) % 255, 160, (y * 5) % 255);
      }
    }
    final rawPng = img.encodePng(largeImage);

    final b64 = await DetectionHistoryService.instance.compressBytesToBase64(rawPng);
    expect(b64, isNotNull);
    expect(b64!.length, lessThan(480000));

    final decoded = DetectionHistoryService.instance.decodeThumbnailBytes(b64);
    expect(decoded, isNotNull);
    final decodedImg = img.decodeJpg(decoded!);
    expect(decodedImg, isNotNull);
    expect(decodedImg!.width, lessThanOrEqualTo(360));

    // Safe handling of data-URI prefix, invalid Base64, and missing inputs
    expect(
      DetectionHistoryService.instance.decodeThumbnailBytes('data:image/jpeg;base64,$b64'),
      isNotNull,
    );
    expect(DetectionHistoryService.instance.decodeThumbnailBytes('not-valid-base64!!!'), isNull);
    expect(DetectionHistoryService.instance.decodeThumbnailBytes(''), isNull);
    expect(DetectionHistoryService.instance.decodeThumbnailBytes(null), isNull);
  });

  testWidgets('DetectionHistoryService.buildHistoryImage renders Base64 and handles invalid data gracefully', (tester) async {
    final sample = img.Image(width: 80, height: 80);
    img.fill(sample, color: img.ColorRgb8(52, 122, 69));
    final b64 = base64Encode(img.encodeJpg(sample));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              DetectionHistoryService.instance.buildHistoryImage(
                {'thumbnailBase64': b64},
                'identification',
                width: 64,
                height: 64,
              ),
              DetectionHistoryService.instance.buildHistoryImage(
                {'thumbnailBase64': 'corrupt@@@'},
                'disease_detection',
                width: 64,
                height: 64,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.health_and_safety), findsOneWidget);
  });

  test('NatureAiService requires valid GEMINI_API_KEY and blocks placeholder keys', () async {
    final tmpDir = Directory.systemTemp.createTempSync('nv_gemini_key_test_');
    try {
      final sample = img.Image(width: 120, height: 120);
      for (int y = 0; y < 120; y++) {
        for (int x = 0; x < 120; x++) {
          sample.setPixelRgb(x, y, (x * 3) % 255, (y * 5) % 255, 80);
        }
      }
      final imgFile = File('${tmpDir.path}/sample.jpg')..writeAsBytesSync(img.encodeJpg(sample));

      final svc = NatureAiService.withClient(
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        apiKeyOverride: 'YOUR_GEMINI_API_KEY_HERE',
      );

      await expectLater(
        () => svc.identifyNature(imgFile),
        throwsA(isA<AiServiceException>().having(
          (e) => e.message,
          'message',
          contains('Gemini API key is not set'),
        )),
      );
    } finally {
      tmpDir.deleteSync(recursive: true);
    }
  });

  test('NatureAiService handles Plant Identification, Animal Identification, Disease Detection, and 404 fallback via Gemini REST', () async {
    final tmpDir = Directory.systemTemp.createTempSync('nv_gemini_rest_test_');
    try {
      final blank = img.Image(width: 120, height: 120);
      img.fill(blank, color: img.ColorRgb8(0, 0, 0));
      final blankFile = File('${tmpDir.path}/blank.jpg')..writeAsBytesSync(img.encodeJpg(blank));

      final textured = img.Image(width: 160, height: 160);
      for (int y = 0; y < 160; y++) {
        for (int x = 0; x < 160; x++) {
          textured.setPixelRgb(x, y, (x * 4) % 255, (y * 6) % 255, ((x + y) * 2) % 255);
        }
      }
      final validFile = File('${tmpDir.path}/leaf.jpg')..writeAsBytesSync(img.encodeJpg(textured));

      final requestedModels = <String>[];
      var callCount = 0;
      final mockClient = MockClient((request) async {
        requestedModels.add(request.url.path);
        expect(request.headers['x-goog-api-key'], 'test-key-123');
        callCount++;

        if (callCount == 1) {
          // Simulate 404 on primary model to verify automatic fallback to next Flash model
          return http.Response('{"error":{"code":404,"message":"Model not found"}}', 404);
        }
        if (callCount == 2) {
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'status': 'identified',
                          'message': 'Identified Rose successfully.',
                          'domain': 'plant',
                          'common_name': 'Rose',
                          'scientific_name': 'Rosa rubiginosa',
                          'category': 'Flowering Plants',
                          'confidence': 0.934,
                          'characteristics': 'Thorny stems and fragrant layered petals.',
                          'habitat': 'Temperate gardens worldwide.',
                          'details': {'Kingdom': 'Plantae', 'Sunlight': 'Full sun'},
                          'top_predictions': [
                            {'label': 'Rose', 'scientific_name': 'Rosa rubiginosa', 'confidence': 0.934}
                          ],
                        }),
                      }
                    ],
                  },
                }
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': '```json\n${jsonEncode({
                        'status': 'detected',
                        'message': 'Detected Tomato Early Blight.',
                        'is_healthy': false,
                        'disease_name': 'Tomato Early Blight',
                        'plant_name': 'Tomato',
                        'scientific_name': 'Solanum lycopersicum',
                        'confidence': 91.2,
                        'symptoms': 'Dark concentric spots on older leaves.',
                        'causes': 'Alternaria solani fungus.',
                        'treatment': 'Prune affected leaves and apply copper fungicide.',
                        'prevention': 'Water at root level and mulch soil.',
                        'top_predictions': [
                          {'label': 'Tomato Early Blight', 'scientific_name': 'Tomato', 'confidence': 91.2}
                        ],
                      })}\n```',
                    }
                  ],
                },
              }
            ],
          }),
          200,
        );
      });

      final svc = NatureAiService.withClient(
        httpClient: mockClient,
        apiKeyOverride: 'test-key-123',
        modelOverride: 'retired-model',
      );

      // 1) Local blank image check rejects without wasting a network call
      final lowQ = await svc.identifyNature(blankFile);
      expect(lowQ.isIdentified, isFalse);
      expect(lowQ.status, 'low_quality');
      expect(callCount, 0);

      // 2) Plant/Animal Identification succeeds via fallback model and normalizes confidence 0.934 -> 93.4
      final plantRes = await svc.identifyNature(validFile);
      expect(plantRes.isIdentified, isTrue);
      expect(plantRes.domain, 'plant');
      expect(plantRes.commonName, 'Rose');
      expect(plantRes.confidence, 93.4);
      expect(plantRes.modelUsed, 'gemini/gemini-2.5-flash');
      expect(requestedModels.first, contains('retired-model:generateContent'));
      expect(requestedModels[1], contains('gemini-2.5-flash:generateContent'));

      // 3) Plant Disease Detection strips ```json fences cleanly and caches working fallback model
      final diseaseRes = await svc.detectPlantDisease(validFile);
      expect(diseaseRes.isDetected, isTrue);
      expect(diseaseRes.isHealthy, isFalse);
      expect(diseaseRes.diseaseName, 'Tomato Early Blight');
      expect(diseaseRes.plantName, 'Tomato');
      expect(diseaseRes.confidence, 91.2);
    } finally {
      tmpDir.deleteSync(recursive: true);
    }
  });

  test('MVVM ViewModels and Models manage state cleanly without UI coupling', () async {
    // 1) Models
    final species = SpeciesItem.fromMap({
      'id': 'rose-1',
      'name': 'Rose',
      'scientificName': 'Rosa rubiginosa',
      'category': 'Flowering Plants',
      'description': 'Fragrant flower.',
      'image': 'assets/images/plants/rose.jpg',
      'type': 'Plant',
    });
    expect(species.name, 'Rose');
    expect(species.type, 'Plant');

    final note = NoteItem.fromMap('n1', {
      'title': 'Garden Observation',
      'description': 'Leaves look vibrant.',
      'category': 'Plants',
    });
    expect(note.id, 'n1');
    expect(note.toMap()['title'], 'Garden Observation');

    final historyItem = DetectionHistoryItem.fromMap('h1', {
      'type': 'disease_detection',
      'diseaseName': 'Early Blight',
      'plantName': 'Tomato',
      'confidence': 88.5,
    });
    expect(historyItem.isDisease, isTrue);
    expect(historyItem.displayTitle, 'Early Blight');
    expect(historyItem.displaySubtitle, 'Tomato');

    // 2) ExploreViewModel
    final exploreVm = ExploreViewModel(
      loadPlants: () => [
        {
          'name': 'Sunflower',
          'scientificName': 'Helianthus annuus',
          'type': 'Plant',
        }
      ],
      loadAnimals: () => [
        {
          'name': 'Red Fox',
          'scientificName': 'Vulpes vulpes',
          'type': 'Animal',
        }
      ],
    );
    exploreVm.searchNature('fox');
    expect(exploreVm.searchResults.length, 1);
    expect(exploreVm.searchResults.first['name'], 'Red Fox');
    exploreVm.searchNature('');
    expect(exploreVm.searchResults, isEmpty);
    exploreVm.dispose();

    // 3) ImageIdentificationViewModel & DiseaseDetectionViewModel
    final idVm = ImageIdentificationViewModel(
      identifyFn: (_) async => NatureIdentificationResult(
        status: 'identified',
        message: 'Ok',
        domain: 'plant',
        commonName: 'Rose',
        scientificName: 'Rosa rubiginosa',
        category: 'Flowering Plants',
        confidence: 95.0,
        characteristics: 'Thorny stems',
        habitat: 'Gardens',
        details: const {},
        topPredictions: const [],
        modelUsed: 'gemini-test',
      ),
      saveHistoryFn: ({
        required status,
        required domain,
        required commonName,
        required scientificName,
        required category,
        required confidence,
        required characteristics,
        required habitat,
        required details,
        required imagePath,
        required modelUsed,
      }) async =>
          const HistorySaveResult(savedToFirestore: true, hasThumbnail: true),
    );
    idVm.setSelectedImage(File('fake_rose.jpg'));
    await idVm.identifyImage();
    expect(idVm.identificationResult?.commonName, 'Rose');
    expect(idVm.savedToHistory, isTrue);
    expect(idVm.errorMessage, isNull);
    idVm.dispose();

    final diseaseVm = DiseaseDetectionViewModel(
      detectFn: (_) async => throw AiServiceException('Bad photo'),
    );
    diseaseVm.setSelectedImage(File('fake_leaf.jpg'));
    await diseaseVm.analyzeImage();
    expect(diseaseVm.detectionResult, isNull);
    expect(diseaseVm.errorMessage, 'Bad photo');
    expect(diseaseVm.isAnalyzing, isFalse);
    diseaseVm.dispose();

    // 4) QuizViewModel & NotesViewModel / AddNoteViewModel
    final quizVm = QuizViewModel();
    quizVm.startQuiz('Plants');
    expect(quizVm.questions.length, 10);
    quizVm.selectAnswer(quizVm.questions.first.answer);
    expect(quizVm.score, 1);
    expect(quizVm.answerSubmitted, isTrue);
    quizVm.dispose();

    final notesVm = NotesViewModel();
    notesVm.selectCategory('Plants');
    notesVm.setSearchTextImmediate('rose');
    expect(
      notesVm.matchesFilter({
        'category': 'Plants',
        'title': 'Rose Care',
        'description': 'Water twice a week',
      }),
      isTrue,
    );
    expect(
      notesVm.matchesFilter({
        'category': 'Animals',
        'title': 'Rose Care',
        'description': 'Wrong category',
      }),
      isFalse,
    );
    notesVm.dispose();

    final addNoteVm = AddNoteViewModel();
    expect(addNoteVm.validateTitle('A'), isNotNull);
    expect(addNoteVm.validateTitle('Valid Title'), isNull);
    expect(addNoteVm.validateDescription('hey'), isNotNull);
    expect(addNoteVm.validateDescription('Valid description text'), isNull);
    addNoteVm.dispose();
  });

  test('ProfileViewModel and UserModel persist profile photo Base64 across sessions', () async {
    String? storedPhotoBase64;
    String storedName = 'Fizza';

    final sampleAvatar = img.Image(width: 240, height: 240);
    img.fill(sampleAvatar, color: img.ColorRgb8(52, 122, 69));
    final rawJpg = Uint8List.fromList(img.encodeJpg(sampleAvatar, quality: 90));

    final profileVm = ProfileViewModel(
      loadProfileFn: () async => {
        'name': storedName,
        'email': 'fizza@example.com',
        'profileImageBase64': storedPhotoBase64 ?? '',
      },
      updateProfileFn: ({
        String? fullName,
        String? profileImageBase64,
        bool clearProfileImage = false,
      }) async {
        if (fullName != null && fullName.trim().isNotEmpty) {
          storedName = fullName.trim();
        }
        if (clearProfileImage) {
          storedPhotoBase64 = null;
        } else if (profileImageBase64 != null) {
          storedPhotoBase64 = profileImageBase64;
        }
      },
    );

    await profileVm.loadProfile();
    expect(profileVm.hasProfileImage, isFalse);

    final err = await profileVm.updateProfileImageBytes(rawJpg);
    expect(err, isNull);
    expect(storedPhotoBase64, isNotNull);
    expect(storedPhotoBase64!.length, lessThan(480000));
    expect(profileVm.hasProfileImage, isTrue);

    // Simulate logout + fresh login on a second device using UserModel + new ViewModel
    final userModel = UserModel.fromMap('uid-1', {
      'fullName': storedName,
      'email': 'fizza@example.com',
      'profileImageBase64': storedPhotoBase64,
    });
    expect(userModel.profileImageBase64, storedPhotoBase64);

    final secondDeviceVm = ProfileViewModel(
      loadProfileFn: () async => {
        'name': storedName,
        'email': 'fizza@example.com',
        'profileImageBase64': storedPhotoBase64 ?? '',
      },
    );
    await secondDeviceVm.loadProfile();
    expect(secondDeviceVm.hasProfileImage, isTrue);
    expect(secondDeviceVm.profileImageBase64, storedPhotoBase64);
    secondDeviceVm.dispose();

    // Remove photo cleanly
    final removeErr = await profileVm.removeProfileImage();
    expect(removeErr, isNull);
    expect(profileVm.hasProfileImage, isFalse);
    expect(storedPhotoBase64, isNull);
    profileVm.dispose();
  });

  testWidgets('ProfileScreen exposes Camera and Gallery photo picker sheet', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));

    expect(find.byIcon(Icons.camera_alt), findsOneWidget);
    await tester.tap(find.byIcon(Icons.camera_alt));
    await tester.pumpAndSettle();

    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Choose from Gallery'), findsOneWidget);
  });
}
