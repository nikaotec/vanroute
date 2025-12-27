import 'package:flutter/material.dart';

class RouteScreen extends StatelessWidget {
  final String? destinationId;
  const RouteScreen({super.key, this.destinationId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Planejamento de Rota')),
      body: const Center(
        child: Text('Route Planning Screen - To be implemented'),
      ),
    );
  }
}
