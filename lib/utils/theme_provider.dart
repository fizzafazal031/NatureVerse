import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  static const String _prefDarkMode = 'natureverse_dark_mode';
  static const String _prefNotifications = 'natureverse_notifications';
  static const String _prefLanguage = 'natureverse_language';

  static ValueNotifier<bool> isDarkMode = ValueNotifier(false);
  static ValueNotifier<double> fontScale = ValueNotifier(1.0);
  static ValueNotifier<bool> notifications = ValueNotifier(true);
  static ValueNotifier<String> language = ValueNotifier('en');

  static const Map<String, String> supportedLanguages = {
    'en': 'English',
    'ur': 'اردو (Urdu)',
    'ar': 'العربية (Arabic)',
    'es': 'Español (Spanish)',
  };

  static Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isDarkMode.value = prefs.getBool(_prefDarkMode) ?? false;
      notifications.value = prefs.getBool(_prefNotifications) ?? true;
      final savedLang = prefs.getString(_prefLanguage) ?? 'en';
      language.value = supportedLanguages.containsKey(savedLang) ? savedLang : 'en';
    } catch (_) {}
  }

  static Future<void> setDarkMode(bool value) async {
    isDarkMode.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefDarkMode, value);
    } catch (_) {}
  }

  static Future<void> setNotifications(bool value) async {
    notifications.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefNotifications, value);
    } catch (_) {}
  }

  static Future<void> setLanguage(String code) async {
    if (!supportedLanguages.containsKey(code)) return;
    language.value = code;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLanguage, code);
    } catch (_) {}
  }

  static String currentLanguageLabel() {
    return supportedLanguages[language.value] ?? 'English';
  }

  static ThemeData lightTheme = ThemeData(
    primarySwatch: Colors.green,
    scaffoldBackgroundColor: const Color(0xFFF7FAF5),
    brightness: Brightness.light,
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF347A45),
      foregroundColor: Colors.white,
    ),
  );

  static ThemeData darkTheme = ThemeData(
    primarySwatch: Colors.green,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF121A14),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1B3322),
      foregroundColor: Colors.white,
    ),
  );
}
