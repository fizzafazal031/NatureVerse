import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:nature_verse/firebase_options.dart';
import 'package:nature_verse/services/favorite_provider.dart';
import 'package:nature_verse/utils/theme_provider.dart';
import 'package:nature_verse/views/auth/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Allow app startup even if .env has not been populated yet; NatureAiService
    // will show a clear setup message when an AI feature is triggered.
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AppSettings.loadSettings();
  await FavoriteProvider.instance.loadFavorites();

  runApp(const NatureVerse());
}

class NatureVerse extends StatelessWidget {
  const NatureVerse({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppSettings.isDarkMode,
      builder: (context, isDark, child) {
        return ValueListenableBuilder<double>(
          valueListenable: AppSettings.fontScale,
          builder: (context, fontSize, child) {
            return ValueListenableBuilder<String>(
              valueListenable: AppSettings.language,
              builder: (context, langCode, child) {
                return MaterialApp(
                  debugShowCheckedModeBanner: false,
                  title: 'NatureVerse',
                  locale: Locale(langCode),

                  theme: AppSettings.lightTheme.copyWith(
                    textTheme: AppSettings.lightTheme.textTheme.apply(
                      fontSizeFactor: fontSize,
                    ),
                  ),

                  darkTheme: AppSettings.darkTheme.copyWith(
                    textTheme: AppSettings.darkTheme.textTheme.apply(
                      fontSizeFactor: fontSize,
                    ),
                  ),

                  themeMode: isDark
                      ? ThemeMode.dark
                      : ThemeMode.light,

                  home: const AuthGate(),
                );
              },
            );
          },
        );
      },
    );
  }
}
