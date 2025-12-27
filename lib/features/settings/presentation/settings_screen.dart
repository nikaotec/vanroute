import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  final int initialTab;
  const SettingsScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: const Center(child: Text('Settings Screen - To be implemented')),
    );
  }
}
