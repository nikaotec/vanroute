import 'package:flutter/material.dart';

class PointDetailScreen extends StatelessWidget {
  final String poiId;
  const PointDetailScreen({super.key, required this.poiId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do Ponto')),
      body: Center(child: Text('POI Detail Screen - ID: $poiId')),
    );
  }
}
