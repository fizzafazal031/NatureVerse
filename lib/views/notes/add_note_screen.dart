
import 'package:flutter/material.dart';

import 'package:nature_verse/viewmodels/notes_viewmodel.dart';

class AddNoteScreen extends StatefulWidget {
  final String? noteId;
  final Map<String, dynamic>? noteData;

  const AddNoteScreen({
    super.key,
    this.noteId,
    this.noteData,
  });

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final AddNoteViewModel _viewModel = AddNoteViewModel();

  final Color primaryColor = const Color(0xFF244B3B);
  final Color backgroundColor = const Color(0xFFF5F3EA);
  final Color sageColor = const Color(0xFFA7BFA8);

  String? get selectedCategory => _viewModel.selectedCategory;
  bool get isSaving => _viewModel.isSaving;
  List<String> get categories => _viewModel.categories;

  bool get isEditing => widget.noteId != null;

  @override
  void initState() {
    super.initState();

    if (isEditing) {
      titleController.text = widget.noteData?['title'] ?? '';
      descriptionController.text =
          widget.noteData?['description'] ?? '';
      _viewModel.initFromNoteData(widget.noteData);
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  String? validateTitle(String? value) => _viewModel.validateTitle(value);

  String? validateDescription(String? value) =>
      _viewModel.validateDescription(value);

  InputDecoration inputDecoration(
      String label,
      String hint,
      IconData icon,
      ) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: primaryColor),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: sageColor.withValues(alpha: 0.5),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: primaryColor,
          width: 1.5,
        ),
      ),
    );
  }

  void showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primaryColor,
      ),
    );
  }

  Future<void> saveNote() async {
    if (!formKey.currentState!.validate()) return;

    final outcome = await _viewModel.saveNote(
      noteId: widget.noteId,
      title: titleController.text,
      description: descriptionController.text,
    );

    if (!mounted) return;

    showMessage(
      outcome.message,
      isError: !outcome.success,
    );

    if (outcome.success) {
      Navigator.pop(context, true);
    }
  }

  void goBack() {
    if (!isSaving) {
      Navigator.pop(context);
    }
  }

  Widget sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Icon(icon, color: primaryColor, size: 23),
          const SizedBox(width: 9),
          Text(
            title,
            style: TextStyle(
              color: primaryColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => PopScope(
      canPop: !isSaving,
      child: Scaffold(
        backgroundColor: backgroundColor,

        appBar: AppBar(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          centerTitle: true,
          leading: IconButton(
            onPressed: goBack,
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(
            isEditing ? 'Edit Note' : 'Add New Note',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        body: SafeArea(
          child: Form(
            key: formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: primaryColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.eco,
                                color: Colors.white,
                                size: 35,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'NatureVerse Notes',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Save useful information about nature.',
                                style: TextStyle(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        sectionTitle(
                          'Note Information',
                          Icons.description_outlined,
                        ),

                        TextFormField(
                          controller: titleController,
                          maxLength: 50,
                          textCapitalization:
                          TextCapitalization.sentences,
                          validator: validateTitle,
                          decoration: inputDecoration(
                            'Title *',
                            'Enter note title',
                            Icons.title,
                          ).copyWith(counterText: ''),
                        ),

                        const SizedBox(height: 22),

                        TextFormField(
                          controller: descriptionController,
                          maxLength: 500,
                          maxLines: 6,
                          textCapitalization:
                          TextCapitalization.sentences,
                          validator: validateDescription,
                          decoration: inputDecoration(
                            'Description *',
                            'Write your note here...',
                            Icons.edit_note,
                          ).copyWith(counterText: ''),
                        ),

                        const SizedBox(height: 22),

                        sectionTitle(
                          'Select Category',
                          Icons.category_outlined,
                        ),

                        DropdownButtonFormField<String>(
                          value: selectedCategory,
                          decoration: inputDecoration(
                            'Category *',
                            'Choose note category',
                            Icons.category,
                          ),
                          hint: const Text('Select category'),
                          items: categories.map((category) {
                            return DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            );
                          }).toList(),
                          validator: (value) {
                            if (value == null) {
                              return 'Category is required';
                            }
                            return null;
                          },
                          onChanged: _viewModel.setCategory,
                        ),

                        const SizedBox(height: 25),
                      ],
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.fromLTRB(
                    20, 14, 20, 18,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, -3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isSaving ? null : goBack,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryColor,
                            side: BorderSide(color: primaryColor),
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: const Text(
                            'Back',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 14),

                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: isSaving ? null : saveNote,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Colors.grey,
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: isSaving
                              ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                              : Text(
                            isEditing
                                ? 'Update Note'
                                : 'Save Note',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
