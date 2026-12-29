import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:nature_verse/services/app_localizations.dart';
import 'package:nature_verse/utils/theme_provider.dart';
import 'package:nature_verse/viewmodels/profile_viewmodel.dart';
import 'package:nature_verse/views/diseases/detection_history_screen.dart';
import 'package:nature_verse/views/home/favorites_screen.dart';
import 'package:nature_verse/widgets/change_password_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileViewModel _viewModel = ProfileViewModel();
  final ImagePicker _picker = ImagePicker();

  String get name => _viewModel.userName;
  String get email => _viewModel.userEmail;

  @override
  void initState() {
    super.initState();
    _viewModel.loadProfile();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _pickAndSaveProfilePhoto(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (image == null || !mounted) return;

      final error = await _viewModel.updateProfileImageFile(File(image.path));
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ?? AppStrings.tr('profile_photo_updated'),
          ),
          backgroundColor: error != null ? Colors.red : const Color(0xFF347A45),
        ),
      );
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

  Future<void> _removeProfilePhoto() async {
    final error = await _viewModel.removeProfileImage();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? AppStrings.tr('profile_photo_removed'),
        ),
        backgroundColor: error != null ? Colors.red : const Color(0xFF347A45),
      ),
    );
  }

  void _showPhotoOptions() {
    if (_viewModel.isUpdatingImage) return;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF347A45)),
                title: Text(AppStrings.tr('take_photo')),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSaveProfilePhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: Color(0xFF347A45),
                ),
                title: Text(AppStrings.tr('choose_from_gallery')),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSaveProfilePhoto(ImageSource.gallery);
                },
              ),
              if (_viewModel.hasProfileImage)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: Text(
                    AppStrings.tr('remove_photo'),
                    style: const TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _removeProfilePhoto();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void editProfile() {
    final TextEditingController nameController =
        TextEditingController(text: name);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(AppStrings.tr('edit_profile')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(AppStrings.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedName = nameController.text.trim();
                if (updatedName.isEmpty) return;

                await _viewModel.updateName(updatedName);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: Text(AppStrings.tr('save')),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => ValueListenableBuilder<String>(
      valueListenable: AppSettings.language,
      builder: (context, _, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(AppStrings.tr('my_profile')),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),

                GestureDetector(
                  onTap: _showPhotoOptions,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 55,
                        backgroundColor: const Color(0xFFE2F2E3),
                        backgroundImage: _viewModel.hasProfileImage
                            ? MemoryImage(_viewModel.profileImageBytes!)
                            : null,
                        child: _viewModel.isUpdatingImage
                            ? const CircularProgressIndicator(
                                color: Color(0xFF347A45),
                              )
                            : (_viewModel.hasProfileImage
                                ? null
                                : const Icon(
                                    Icons.person,
                                    size: 65,
                                    color: Color(0xFF347A45),
                                  )),
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF347A45),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 15),

                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  email,
                  style: const TextStyle(
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: editProfile,
                    icon: const Icon(Icons.edit),
                    label: Text(AppStrings.tr('edit_profile')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF347A45),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.favorite, color: Colors.pink),
                    title: Text(AppStrings.tr('my_favorites')),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FavoritesScreen(),
                        ),
                      );
                    },
                  ),
                ),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.history, color: Color(0xFF347A45)),
                    title: Text(AppStrings.tr('scan_history')),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const DetectionHistoryScreen(),
                        ),
                      );
                    },
                  ),
                ),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.lock, color: Colors.green),
                    title: Text(AppStrings.tr('change_password')),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => showChangePasswordDialog(context),
                  ),
                ),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.info, color: Colors.blue),
                    title: Text(AppStrings.tr('about_natureverse')),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'NatureVerse',
                        applicationVersion: '1.0.0',
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
    );
  }
}
