import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:nature_verse/services/app_localizations.dart';
import 'package:nature_verse/services/detection_history_service.dart';
import 'package:nature_verse/viewmodels/detection_history_viewmodel.dart';

class DetectionHistoryScreen extends StatefulWidget {
  final String initialFilter; // 'all' | 'identification' | 'disease_detection'

  const DetectionHistoryScreen({
    super.key,
    this.initialFilter = 'all',
  });

  @override
  State<DetectionHistoryScreen> createState() => _DetectionHistoryScreenState();
}

class _DetectionHistoryScreenState extends State<DetectionHistoryScreen> {
  late final DetectionHistoryViewModel _viewModel;

  String get _filter => _viewModel.filter;

  @override
  void initState() {
    super.initState();
    _viewModel = DetectionHistoryViewModel(initialFilter: widget.initialFilter);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  String _formatDate(Map<String, dynamic> data) {
    final ts = data['createdAt'];
    DateTime? dt;
    if (ts is Timestamp) {
      dt = ts.toDate().toLocal();
    } else if (data['detectedAtIso'] != null) {
      dt = DateTime.tryParse(data['detectedAtIso'].toString())?.toLocal();
    }
    if (dt == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  Future<void> _editItem(String docId, Map<String, dynamic> data) async {
    final type = (data['type'] ?? 'identification').toString();
    final initialTitle = type == 'disease_detection'
        ? (data['diseaseName'] ?? '').toString()
        : (data['commonName'] ?? '').toString();
    final titleController = TextEditingController(text: initialTitle);
    final notesController = TextEditingController(
      text: (data['userNotes'] ?? '').toString(),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Scan Record'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Result Title',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Personal Notes',
                    hintText: 'Add observation or follow-up notes...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppStrings.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF347A45),
                foregroundColor: Colors.white,
              ),
              child: Text(AppStrings.tr('save')),
            ),
          ],
        );
      },
    );

    if (saved == true && mounted) {
      try {
        await _viewModel.updateItem(
          docId: docId,
          title: titleController.text,
          notes: notesController.text,
          type: type,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('History record updated.')),
        );
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update history record.')),
        );
      }
    }
  }

  Future<void> _deleteItem(String docId, Map<String, dynamic> data) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Scan Record?'),
          content: const Text('This will permanently remove this scan and its image from your history.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(AppStrings.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(AppStrings.tr('delete')),
            ),
          ],
        );
      },
    );

    if (confirm == true && mounted) {
      try {
        await _viewModel.deleteItem(docId);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('History record deleted.')),
        );
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete history record.')),
        );
      }
    }
  }

  Widget _buildScanImage(
    Map<String, dynamic> data,
    String type, {
    required double width,
    required double height,
    double radius = 10,
  }) {
    return DetectionHistoryService.instance.buildHistoryImage(
      data,
      type,
      width: width,
      height: height,
      radius: radius,
    );
  }

  void _openDetailsSheet(String docId, Map<String, dynamic> data) {
    final type = (data['type'] ?? 'identification').toString();
    final isDisease = type == 'disease_detection';
    final title = isDisease
        ? (data['diseaseName'] ?? 'Unknown Disease').toString()
        : (data['commonName'] ?? 'Unknown Species').toString();
    final subtitle = isDisease
        ? '${data['plantName'] ?? ''}${(data['scientificName'] ?? '').toString().isNotEmpty ? ' (${data['scientificName']})' : ''}'
        : (data['scientificName'] ?? '').toString();
    final confidence = (data['confidence'] as num?)?.toDouble() ?? 0.0;
    final dateStr = _formatDate(data);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.94,
          minChildSize: 0.45,
          builder: (_, controller) {
            return SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildScanImage(
                    data,
                    type,
                    width: double.infinity,
                    height: 220,
                    radius: 14,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontStyle: isDisease ? FontStyle.normal : FontStyle.italic,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Chip(
                        label: Text(isDisease ? 'Disease Detection' : 'Species Identification'),
                        backgroundColor: Colors.green.shade100,
                        labelStyle: const TextStyle(color: Colors.black87),
                      ),
                      Chip(
                        label: Text('Confidence: ${confidence.toStringAsFixed(1)}%'),
                        backgroundColor: Colors.orange.shade100,
                        labelStyle: const TextStyle(color: Colors.black87),
                      ),
                    ],
                  ),
                  if (dateStr.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Scanned: $dateStr',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                  if (isDisease) ...[
                    _detailBlock('Symptoms', (data['symptoms'] ?? '').toString()),
                    _detailBlock('Possible Causes', (data['causes'] ?? '').toString()),
                    _detailBlock('Treatment', (data['treatment'] ?? '').toString()),
                    _detailBlock('Prevention', (data['prevention'] ?? '').toString()),
                  ] else ...[
                    _detailBlock('Category', (data['category'] ?? '').toString()),
                    _detailBlock('Characteristics', (data['characteristics'] ?? '').toString()),
                    _detailBlock('Habitat', (data['habitat'] ?? '').toString()),
                  ],
                  _detailBlock('Personal Notes', (data['userNotes'] ?? '').toString()),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _editItem(docId, data);
                          },
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(AppStrings.tr('edit')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _deleteItem(docId, data);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.delete_outline),
                          label: Text(AppStrings.tr('delete')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _detailBlock(String title, String body) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(height: 1.45)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = _viewModel.historyStream;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr('scan_history')),
        backgroundColor: const Color(0xFF347A45),
        foregroundColor: Colors.white,
      ),
      body: !_viewModel.hasSignedInUser || stream == null
          ? const Center(
              child: Text('Please login to view your scan history.'),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: _filter == 'all',
                          onSelected: (_) => _viewModel.setFilter('all'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Plant & Animal ID'),
                          selected: _filter == 'identification',
                          onSelected: (_) =>
                              _viewModel.setFilter('identification'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Disease Scans'),
                          selected: _filter == 'disease_detection',
                          onSelected: (_) =>
                              _viewModel.setFilter('disease_detection'),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: stream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text('Unable to load scan history. Please try again.'),
                        );
                      }
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(color: Color(0xFF347A45)),
                        );
                      }

                      final docs = (snapshot.data?.docs ?? []).where((doc) {
                        if (_filter == 'all') return true;
                        return doc.data()['type'] == _filter;
                      }).toList();

                      if (docs.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.history, size: 70, color: Colors.grey),
                                SizedBox(height: 12),
                                Text(
                                  'No Scan History Yet',
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Your plant/animal identifications and disease detections will appear here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data();
                          final type = (data['type'] ?? 'identification').toString();
                          final isDisease = type == 'disease_detection';
                          final title = isDisease
                              ? (data['diseaseName'] ?? 'Unknown Disease').toString()
                              : (data['commonName'] ?? 'Unknown Species').toString();
                          final subtitle = isDisease
                              ? (data['plantName'] ?? '').toString()
                              : (data['scientificName'] ?? '').toString();
                          final confidence = (data['confidence'] as num?)?.toDouble() ?? 0.0;
                          final notes = (data['userNotes'] ?? '').toString().trim();
                          final dateStr = _formatDate(data);

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _openDetailsSheet(doc.id, data),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        _buildScanImage(
                                          data,
                                          type,
                                          width: 64,
                                          height: 64,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                title,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              if (subtitle.isNotEmpty)
                                                Text(
                                                  subtitle,
                                                  style: TextStyle(
                                                    fontStyle: isDisease
                                                        ? FontStyle.normal
                                                        : FontStyle.italic,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${isDisease ? "Disease Scan" : "Species ID"} • ${confidence.toStringAsFixed(1)}%${dateStr.isNotEmpty ? " • $dateStr" : ""}',
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          onSelected: (val) {
                                            if (val == 'edit') {
                                              _editItem(doc.id, data);
                                            } else if (val == 'delete') {
                                              _deleteItem(doc.id, data);
                                            }
                                          },
                                          itemBuilder: (context) => [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.edit_outlined, size: 18),
                                                  const SizedBox(width: 8),
                                                  Text(AppStrings.tr('edit')),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons.delete_outline,
                                                    color: Colors.red,
                                                    size: 18,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(AppStrings.tr('delete')),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    if (isDisease &&
                                        (data['treatment'] ?? '').toString().trim().isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        'Treatment: ${data['treatment']}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ],
                                    if (notes.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        'Note: $notes',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF347A45),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    ),
    );
  }
}
