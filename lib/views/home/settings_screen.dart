import 'package:flutter/material.dart';

import 'package:nature_verse/services/app_localizations.dart';
import 'package:nature_verse/utils/theme_provider.dart';
import 'package:nature_verse/viewmodels/settings_viewmodel.dart';
import 'package:nature_verse/widgets/change_password_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsViewModel _viewModel = SettingsViewModel();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _pickLanguage(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(AppStrings.tr('select_language')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: AppSettings.supportedLanguages.entries.map((entry) {
              final isSelected = _viewModel.languageCode == entry.key;
              return ListTile(
                title: Text(entry.value),
                trailing: isSelected
                    ? const Icon(Icons.check, color: Color(0xFF347A45))
                    : null,
                onTap: () async {
                  await _viewModel.setLanguage(entry.key);
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final isDark = _viewModel.isDarkMode;
        return Scaffold(
          appBar: AppBar(
            title: Text(AppStrings.tr('settings')),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr('appearance'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                // Dark Mode
                Card(
                  child: SwitchListTile(
                    secondary: const Icon(Icons.dark_mode),
                    title: Text(AppStrings.tr('dark_mode')),
                    subtitle: Text(
                      isDark
                          ? AppStrings.tr('dark_mode_on')
                          : AppStrings.tr('light_mode_on'),
                    ),
                    value: isDark,
                    onChanged: _viewModel.setDarkMode,
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  AppStrings.tr('preferences'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                // Notifications
                Card(
                  child: SwitchListTile(
                    secondary: const Icon(Icons.notifications),
                    title: Text(AppStrings.tr('notifications')),
                    subtitle: Text(AppStrings.tr('enable_notifications')),
                    value: _viewModel.notificationsEnabled,
                    onChanged: _viewModel.setNotifications,
                  ),
                ),

                // Language Selector
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.language, color: Color(0xFF347A45)),
                    title: Text(AppStrings.tr('language')),
                    subtitle: Text(_viewModel.currentLanguageLabel),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => _pickLanguage(context),
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  AppStrings.tr('account_security'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                // Change Password
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.lock, color: Color(0xFF347A45)),
                    title: Text(AppStrings.tr('change_password')),
                    subtitle: Text(AppStrings.tr('change_password_sub')),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => showChangePasswordDialog(context),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
