import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Environmental Sound Classifier')),
      body: const Center(child: Text('Start by recording an environmental sound.')),
    );
  }
}
