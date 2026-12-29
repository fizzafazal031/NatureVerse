
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nature_verse/models/ai_models.dart';
import 'package:nature_verse/viewmodels/image_identification_viewmodel.dart';
import 'package:nature_verse/views/diseases/detection_history_screen.dart';

class ImageIdentificationScreen extends StatefulWidget {
  const ImageIdentificationScreen({super.key});

  @override
  State<ImageIdentificationScreen> createState() =>
      _ImageIdentificationScreenState();
}

class _ImageIdentificationScreenState
    extends State<ImageIdentificationScreen> {

  final ImagePicker picker = ImagePicker();
  final ImageIdentificationViewModel _viewModel =
      ImageIdentificationViewModel();

  File? get selectedImage => _viewModel.selectedImage;
  bool get isIdentifying => _viewModel.isIdentifying;
  NatureIdentificationResult? get identificationResult =>
      _viewModel.identificationResult;
  String? get errorMessage => _viewModel.errorMessage;
  bool get savedToHistory => _viewModel.savedToHistory;

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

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
          content: Text('Could not pick image. Please try again.'),
        ),
      );
    }
  }

  Future<void> identifyImage() => _viewModel.identifyImage();

  Widget _buildResultContent(BuildContext context) {
    if (isIdentifying) {
      return const Column(
        children: [
          CircularProgressIndicator(
            color: Color(0xFF347A45),
          ),
          SizedBox(height: 14),
          Text(
            'Identifying image with AI...',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 6),
          Text(
            'Analyzing species features, category, and habitat.',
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
            'Identification Failed',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            errorMessage!,
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    final result = identificationResult;
    if (result == null) {
      return const Column(
        children: [
          Icon(
            Icons.nature,
            size: 40,
            color: Colors.green,
          ),
          SizedBox(height: 10),
          Text(
            'Identification Result Will Appear Here',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Name, category, scientific name, '
                'and information will appear after AI analysis.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    if (!result.isIdentified) {
      final heading = result.status == 'low_quality'
          ? 'Low Quality Image'
          : result.status == 'unsupported'
              ? 'Unsupported Image'
              : 'Could Not Identify Clearly';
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
          const SizedBox(height: 8),
          Text(
            result.message.isNotEmpty
                ? result.message
                : 'Please capture or choose a clearer photo of a plant or animal.',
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
              result.domain == 'animal' ? Icons.pets : Icons.eco,
              size: 32,
              color: const Color(0xFF347A45),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.commonName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (result.scientificName.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      result.scientificName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: Colors.grey,
                      ),
                    ),
                  ],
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
            if (result.category.isNotEmpty)
              Chip(
                label: Text(result.category),
                backgroundColor: Colors.green.shade100,
                labelStyle: const TextStyle(color: Colors.black87),
              ),
            Chip(
              label: Text('Confidence: ${result.confidence.toStringAsFixed(1)}%'),
              backgroundColor: Colors.orange.shade100,
              labelStyle: const TextStyle(color: Colors.black87),
            ),
          ],
        ),
        if (result.characteristics.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'Characteristics',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            result.characteristics,
            style: const TextStyle(height: 1.45),
          ),
        ],
        if (result.habitat.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Habitat',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            result.habitat,
            style: const TextStyle(height: 1.45),
          ),
        ],
        if (result.details.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Additional Details',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 6),
          ...result.details.entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('${entry.key}: ${entry.value}'),
            ),
          ),
        ],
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
        title: const Text('Image Identification'),
        backgroundColor: const Color(0xFF347A45),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Scan History',
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DetectionHistoryScreen(
                    initialFilter: 'identification',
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
              'Nature Image Identifier 🌿',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              'Identify plants, insects, animals, birds, '
                  'reptiles and amphibians using an image.',
              style: TextStyle(fontSize: 15),
            ),

            const SizedBox(height: 25),

            // Image Preview
            Container(
              height: 260,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.green),
              ),

              child: selectedImage == null
                  ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.image_search,
                    size: 65,
                    color: Colors.green,
                  ),
                  SizedBox(height: 12),
                  Text('Select an Image'),
                  Text('Camera or Gallery'),
                ],
              )
                  : ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.file(
                  selectedImage!,
                  fit: BoxFit.cover,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // Camera
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isIdentifying ? null : () => pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Capture Image'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF347A45),
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Gallery
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: isIdentifying ? null : () => pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Choose from Gallery'),
              ),
            ),

            const SizedBox(height: 20),

            // Identify Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: (selectedImage == null || isIdentifying)
                    ? null
                    : identifyImage,
                icon: isIdentifying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.search),
                label: Text(isIdentifying ? 'Identifying...' : 'Identify Image'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Identification Result',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
