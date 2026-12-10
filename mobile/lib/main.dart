import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const EnvironmentalSoundClassifierApp());
}

class EnvironmentalSoundClassifierApp extends StatelessWidget {
  const EnvironmentalSoundClassifierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Environmental Sound Classifier',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}
