
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nature_verse/models/ai_models.dart';
import 'package:nature_verse/viewmodels/disease_detection_viewmodel.dart';
import 'package:nature_verse/views/diseases/detection_history_screen.dart';

class DiseaseDetectionScreen extends StatefulWidget {
  const DiseaseDetectionScreen({super.key});

  @override
  State<DiseaseDetectionScreen> createState() =>
      _DiseaseDetectionScreenState();
}

class _DiseaseDetectionScreenState
    extends State<DiseaseDetectionScreen> {

  final ImagePicker picker = ImagePicker();
  final DiseaseDetectionViewModel _viewModel = DiseaseDetectionViewModel();

  File? get selectedImage => _viewModel.selectedImage;
  bool get isAnalyzing => _viewModel.isAnalyzing;
  DiseaseDetectionResult? get detectionResult => _viewModel.detectionResult;
  String? get errorMessage => _viewModel.errorMessage;
  bool get savedToHistory => _viewModel.savedToHistory;

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  // Select image from camera or gallery
  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (image != null && mounted) {
        _viewModel.setSelectedImage(File(image.path));
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message ?? 'Permission denied or camera/gallery unavailable.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not select image. Please try again.'),
        ),
      );
    }
  }

  // Analyze image
  Future<void> analyzeImage() async {
    if (selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an image first'),
        ),
      );
      return;
    }

    await _viewModel.analyzeImage();
  }

  Widget _buildSectionBlock(String title, String body) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildResultContent(BuildContext context) {
    if (isAnalyzing) {
      return const Column(
        children: [
          CircularProgressIndicator(
            color: Color(0xFF347A45),
          ),
          SizedBox(height: 14),
          Text(
            'Analyzing plant leaf...',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Running AI disease classification and health check.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    if (errorMessage != null) {
      return Column(
        children: [
          const Icon(
            Icons.error_outline,
            size: 40,
            color: Colors.red,
          ),
          const SizedBox(height: 10),
          const Text(
            'Analysis Failed',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            errorMessage!,
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    final result = detectionResult;
    if (result == null) {
      return const Column(
        children: [
          Icon(
            Icons.eco,
            size: 40,
            color: Colors.green,
          ),
          SizedBox(height: 10),
          Text(
            'Your Result Will Appear Here',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Plant name, disease information, '
                'confidence score and treatment '
                'will appear after AI analysis.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    if (!result.isDetected) {
      final heading = result.status == 'low_quality'
          ? 'Low Quality Leaf Image'
          : result.status == 'unsupported'
              ? 'Not a Plant Leaf Image'
              : 'Leaf Unclear or Unrecognized';
      return Column(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 40,
            color: Colors.orange,
          ),
          const SizedBox(height: 10),
          Text(
            heading,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            result.message.isNotEmpty
                ? result.message
                : 'Please capture or upload a clear close-up photo of a plant leaf.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              result.isHealthy
                  ? Icons.check_circle
                  : Icons.warning_amber_rounded,
              size: 32,
              color: result.isHealthy ? const Color(0xFF347A45) : Colors.orange,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.diseaseName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    result.scientificName.isNotEmpty
                        ? '${result.plantName} (${result.scientificName})'
                        : result.plantName,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            Chip(
              label: Text(result.isHealthy ? 'Status: Healthy' : 'Status: Disease Detected'),
              backgroundColor: result.isHealthy
                  ? Colors.green.shade100
                  : Colors.red.shade100,
              labelStyle: const TextStyle(color: Colors.black87),
            ),
            Chip(
              label: Text('Confidence: ${result.confidence.toStringAsFixed(1)}%'),
              backgroundColor: Colors.orange.shade100,
              labelStyle: const TextStyle(color: Colors.black87),
            ),
          ],
        ),
        _buildSectionBlock('Symptoms & Characteristics', result.symptoms),
        _buildSectionBlock('Possible Causes', result.causes),
        _buildSectionBlock('Treatment Recommendations', result.treatment),
        _buildSectionBlock('Prevention Tips', result.prevention),
        if (savedToHistory) ...[
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.cloud_done_outlined, size: 16, color: Color(0xFF347A45)),
              SizedBox(width: 6),
              Text(
                'Saved to your detection history',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Disease Detection'),
        backgroundColor: const Color(0xFF347A45),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Disease Scan History',
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DetectionHistoryScreen(
                    initialFilter: 'disease_detection',
                  ),
                ),
              );
            },
          ),
        ],
      ),

      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text(
              'Plant & Image Identification 🌿',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Capture a plant image or upload one '
                  'from your device to identify plants '
                  'and detect possible diseases.',
              style: TextStyle(fontSize: 15),
            ),

            const SizedBox(height: 25),

            // Image Preview
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.green.shade300,
                ),
              ),

              child: selectedImage == null
                  ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo,
                    size: 65,
                    color: Colors.green,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No Image Selected',
                    style: TextStyle(fontSize: 17),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Capture or upload a plant image',
                  ),
                ],
              )
                  : ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.file(
                  selectedImage!,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // Camera Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isAnalyzing
                    ? null
                    : () {
                        pickImage(ImageSource.camera);
                      },
                icon: const Icon(Icons.camera_alt),
                label: const Text('Capture from Camera'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF347A45),
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Gallery Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: isAnalyzing
                    ? null
                    : () {
                        pickImage(ImageSource.gallery);
                      },
                icon: const Icon(Icons.photo_library),
                label: const Text('Upload from Gallery'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.green,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Analyze Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: (selectedImage == null || isAnalyzing)
                    ? null
                    : analyzeImage,
                icon: isAnalyzing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.search),
                label: Text(
                  isAnalyzing ? 'Analyzing...' : 'Analyze Image',
                  style: const TextStyle(fontSize: 17),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // Result Section
            const Text(
              'Detection Result',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(15),
              ),

              child: _buildResultContent(context),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
