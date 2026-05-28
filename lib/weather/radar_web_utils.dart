// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

// Web-only helper that opens OpenStreetMap in a new browser tab.
import 'dart:html' as html;

void openWebMap(double latitude, double longitude) {
  final url = 'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude#map=13/$latitude/$longitude';
  html.window.open(url, '_blank');
}
