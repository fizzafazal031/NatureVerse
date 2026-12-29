import 'package:flutter/foundation.dart';

import 'package:nature_verse/utils/theme_provider.dart';

/// ViewModel binding app settings (theme, language, notifications) to SettingsScreen.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel() {
    AppSettings.isDarkMode.addListener(_relay);
    AppSettings.notifications.addListener(_relay);
    AppSettings.language.addListener(_relay);
  }

  bool get isDarkMode => AppSettings.isDarkMode.value;
  bool get notificationsEnabled => AppSettings.notifications.value;
  String get languageCode => AppSettings.language.value;
  String get currentLanguageLabel => AppSettings.currentLanguageLabel();

  Future<void> setDarkMode(bool value) => AppSettings.setDarkMode(value);

  Future<void> setNotifications(bool value) =>
      AppSettings.setNotifications(value);

  Future<void> setLanguage(String code) => AppSettings.setLanguage(code);

  void _relay() => notifyListeners();

  @override
  void dispose() {
    AppSettings.isDarkMode.removeListener(_relay);
    AppSettings.notifications.removeListener(_relay);
    AppSettings.language.removeListener(_relay);
    super.dispose();
  }
}
