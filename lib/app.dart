import 'package:flutter/material.dart';

import 'repositories/info_item_repository.dart';
import 'screens/home_screen.dart';
import 'services/ai_extraction_service.dart';
import 'services/database_service.dart';
import 'services/mock_ai_extraction_service.dart';
import 'services/notification_service.dart';

class LifeBitsApp extends StatelessWidget {
  const LifeBitsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = InfoItemRepository(DatabaseService.instance);
    final AiExtractionService aiExtractionService = MockAiExtractionService();
    final notificationService = NotificationService.instance;
    const seedColor = Color(0xFF7CA982);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '拾光 LifeBits',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          primary: seedColor,
          surface: const Color(0xFFFFFCF6),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFFCF6),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: Color(0xFFFFFCF6),
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.black.withAlpha(15)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.black.withAlpha(20)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.black.withAlpha(20)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: seedColor, width: 1.4),
          ),
        ),
      ),
      home: HomeScreen(
        repository: repository,
        aiExtractionService: aiExtractionService,
        notificationService: notificationService,
      ),
    );
  }
}
