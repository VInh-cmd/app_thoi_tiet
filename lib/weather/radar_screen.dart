import 'package:flutter/material.dart';

class RadarScreen extends StatelessWidget {
  const RadarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Radar thời tiết")),
      body: const Center(
        child: Text(
          "Nơi đây sẽ chứa bản đồ Google Maps hoặc Mapbox sau này :v",
        ),
      ),
    );
  }
}
