
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nature_verse/viewmodels/notes_viewmodel.dart';
import 'package:nature_verse/views/notes/add_note_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController searchController =
  TextEditingController();
  final NotesViewModel _viewModel = NotesViewModel();

  final Color backgroundColor = const Color(0xFFF5F3EA);
  final Color primaryColor = const Color(0xFF244B3B);
  final Color sageColor = const Color(0xFFA7BFA8);

  String get selectedCategory => _viewModel.selectedCategory;
  String get searchText => _viewModel.searchText;
  List<String> get categories => _viewModel.categories;
  Stream<QuerySnapshot<Map<String, dynamic>>>? get notesStream =>
      _viewModel.notesStream;

  @override
  void dispose() {
    searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  String getErrorMessage(Object? error) => _viewModel.getErrorMessage(error);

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

  void handleSearch(String value) => _viewModel.handleSearch(value);

  Future<void> openAddNote() async {
    if (!_viewModel.isSignedIn) {
      showMessage('Please login first.', isError: true);
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddNoteScreen(),
      ),
    );
  }

  Future<void> openEditNote(
      String noteId,
      Map<String, dynamic> note,
      ) async {
    if (!_viewModel.isSignedIn) {
      showMessage('Please login first.', isError: true);
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddNoteScreen(
          noteId: noteId,
          noteData: note,
        ),
      ),
    );
  }

  Future<void> deleteNote(String noteId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Delete Note?',
            style: TextStyle(color: primaryColor),
          ),
          content: const Text(
            'Are you sure you want to delete this note?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    final error = await _viewModel.deleteNote(noteId);
    if (!mounted) return;
    if (error == null) {
      showMessage('Note deleted successfully!');
    } else {
      showMessage(error, isError: true);
    }
  }

  // Compact Search Bar
  Widget buildSearchBar() {
    return SizedBox(
      height: 42,
      child: TextField(
        controller: searchController,
        onChanged: handleSearch,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Search your notes...',
          hintStyle: const TextStyle(fontSize: 12),
          prefixIcon: Icon(
            Icons.search,
            color: primaryColor,
            size: 20,
          ),
          suffixIcon: searchController.text.isNotEmpty
              ? IconButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              searchController.clear();
              _viewModel.setSearchTextImmediate('');
            },
            icon: const Icon(Icons.close, size: 18),
          )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 5,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // Compact Category Filters
  Widget buildCategoryFilters() {
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) =>
        const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;

          return ChoiceChip(
            label: Text(category),
            selected: isSelected,
            selectedColor: primaryColor,
            backgroundColor: Colors.white,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(
              horizontal: 5,
            ),
            labelStyle: TextStyle(
              fontSize: 10,
              color: isSelected ? Colors.white : primaryColor,
              fontWeight: FontWeight.w600,
            ),
            onSelected: (_) => _viewModel.selectCategory(category),
          );
        },
      ),
    );
  }

  // Compact Vertical Note Card
  Widget buildNoteCard(
      String noteId,
      Map<String, dynamic> note,
      ) {
    final title = (note['title'] ?? '').toString();
    final description =
    (note['description'] ?? '').toString();
    final category = (note['category'] ?? '').toString();

    return InkWell(
      onTap: () => openEditNote(noteId, note),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 7,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  constraints: const BoxConstraints(
                    maxWidth: 150,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: sageColor.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const Spacer(),

                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  iconSize: 19,
                  icon: Icon(
                    Icons.more_vert,
                    color: primaryColor,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      openEditNote(noteId, note);
                    } else if (value == 'delete') {
                      deleteNote(noteId);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 5),

            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                height: 1.3,
              ),
            ),

            const SizedBox(height: 5),

            Row(
              children: [
                Icon(
                  Icons.eco_outlined,
                  size: 14,
                  color: primaryColor,
                ),
                const SizedBox(width: 5),
                Text(
                  'NatureVerse Note',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                ),
                const Spacer(),
                Text(
                  'View / Edit',
                  style: TextStyle(
                    fontSize: 10,
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Vertical Notes List
  Widget buildNotesList(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> notes,
      ) {
    final visibleNotes = notes.where((doc) {
      final note = doc.data();

      final title = (note['title'] ?? '')
          .toString()
          .toLowerCase();

      final description = (note['description'] ?? '')
          .toString()
          .toLowerCase();

      final matchesSearch =
          title.contains(searchText) ||
              description.contains(searchText);

      final matchesCategory =
          selectedCategory == 'All' ||
              note['category'] == selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();

    if (visibleNotes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.note_alt_outlined,
              size: 48,
              color: sageColor,
            ),
            const SizedBox(height: 8),
            Text(
              notes.isEmpty
                  ? 'No Notes Yet'
                  : 'No Matching Notes',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              notes.isEmpty
                  ? 'Create your first nature note!'
                  : 'Try another search or category.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 85),
      itemCount: visibleNotes.length,
      itemBuilder: (context, index) {
        final doc = visibleNotes[index];

        return buildNoteCard(
          doc.id,
          doc.data(),
        );
      },
    );
  }

  Widget buildErrorView(Object? error) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 45,
            color: sageColor,
          ),
          const SizedBox(height: 10),
          Text(
            getErrorMessage(error),
            textAlign: TextAlign.center,
            style: TextStyle(color: primaryColor),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {});
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_viewModel.isSignedIn) {
      return Scaffold(
        backgroundColor: backgroundColor,
        body: const Center(
          child: Text('Please login to view your notes.'),
        ),
      );
    }

    final stream = notesStream;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Scaffold(
      backgroundColor: backgroundColor,

      floatingActionButton: FloatingActionButton.extended(
        onPressed: openAddNote,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add, size: 20),
        label: const Text(
          'New Note',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            14,
            5,
            14,
            4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Very Compact Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'My Notes',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: sageColor.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.edit_note,
                      color: primaryColor,
                      size: 22,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 7),

              // Small Collection Counter
              StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: stream,
                builder: (context, snapshot) {
                  final totalNotes =
                      snapshot.data?.docs.length ?? 0;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.sticky_note_2_outlined,
                          color: Colors.white,
                          size: 21,
                        ),
                        const SizedBox(width: 9),
                        const Expanded(
                          child: Text(
                            'Your Notes Collection',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '$totalNotes Notes',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 7),

              buildSearchBar(),

              const SizedBox(height: 5),

              buildCategoryFilters(),

              const SizedBox(height: 6),

              // All Notes Heading
              Row(
                children: [
                  Text(
                    'All Notes',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  const Spacer(),
                  StreamBuilder<
                      QuerySnapshot<Map<String, dynamic>>>(
                    stream: stream,
                    builder: (context, snapshot) {
                      final allNotes =
                          snapshot.data?.docs ?? [];

                      final count = allNotes.where((doc) {
                        final note = doc.data();

                        final title =
                        (note['title'] ?? '')
                            .toString()
                            .toLowerCase();

                        final description =
                        (note['description'] ?? '')
                            .toString()
                            .toLowerCase();

                        final matchesSearch =
                            title.contains(searchText) ||
                                description.contains(searchText);

                        final matchesCategory =
                            selectedCategory == 'All' ||
                                note['category'] == selectedCategory;

                        return matchesSearch && matchesCategory;
                      }).length;

                      return Text(
                        '$count found',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 5),

              // Vertical Notes Display
              Expanded(
                child: StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return buildErrorView(snapshot.error);
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return Center(
                        child: CircularProgressIndicator(
                          color: primaryColor,
                        ),
                      );
                    }

                    final notes = snapshot.data?.docs ?? [];

                    return buildNotesList(notes);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
