
import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const FootVisionApp());
}

class FootVisionApp extends StatelessWidget {
  const FootVisionApp({super.key});

  static const Color backgroundColor = Color(0xFF06110D);
  static const Color cardColor = Color(0xFF102019);
  static const Color accentColor = Color(0xFF00E676);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FootVision AI',

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: backgroundColor,

        colorScheme: const ColorScheme.dark(
          primary: accentColor,
          secondary: Color(0xFF36D99A),
          surface: cardColor,
          onPrimary: Colors.black,
          onSurface: Colors.white,
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: backgroundColor,
          foregroundColor: Colors.white,
          elevation: 0,
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accentColor,
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),

      home: const SplashScreen(),
    );
  }
}
