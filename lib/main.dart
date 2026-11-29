
import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const FootVisionApp());
}

class FootVisionApp extends StatelessWidget {
  const FootVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FootVision AI',
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
      ),

      // Removed const here
      home: LoginScreen(),
    );
  }
}
