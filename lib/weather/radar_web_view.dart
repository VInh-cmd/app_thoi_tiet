// This file is only used on web to embed a map without Google Maps API key.
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

Widget buildWebRadarMap(double latitude, double longitude) {
  final String viewId = 'osm-map-$latitude-$longitude';
  final double padding = 0.03;
  final String left = (longitude - padding).toString();
  final String right = (longitude + padding).toString();
  final String top = (latitude + padding).toString();
  final String bottom = (latitude - padding).toString();

  // Register a simple iframe view for OpenStreetMap.
  // ignore: undefined_prefixed_name
  ui.platformViewRegistry.registerViewFactory(viewId, (int _) {
    final html.IFrameElement element = html.IFrameElement()
      ..src = 'https://www.openstreetmap.org/export/embed.html?bbox=$left%2C$bottom%2C$right%2C$top&layer=mapnik&marker=$latitude%2C$longitude'
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%';
    return element;
  });

  return HtmlElementView(viewType: viewId);
}
