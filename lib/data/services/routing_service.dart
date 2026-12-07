import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// Decoded road-routing result from `obpark-maps` `GET /routing/directions`.
class DirectionsResult {
  final List<LatLng> points;
  final double distanceKm;
  final int durationMinutes;

  const DirectionsResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
  });
}

/// Fetches road route polylines and ETA metrics from `obpark-maps`.
class RoutingService {
  final http.Client _client;

  RoutingService({http.Client? client}) : _client = client ?? http.Client();

  String get _mapsBaseUrl {
    if (dotenv.isInitialized) {
      final url = dotenv.maybeGet('MAPS_SERVICE_URL')?.trim();
      if (url != null && url.isNotEmpty) {
        return url.replaceAll(RegExp(r'/+$'), '');
      }
    }
    return 'https://maps.obpark.in';
  }

  /// Parses a `GET /routing/directions` JSON body into [DirectionsResult].
  /// GeoJSON coordinates are `[longitude, latitude]`, swapped to `LatLng(lat, lng)`.
  static DirectionsResult? parseDirectionsJson(Map<String, dynamic> json) {
    final geometry = json['geometry'];
    if (geometry is! Map) return null;

    final rawCoords = geometry['coordinates'];
    if (rawCoords is! List || rawCoords.length < 2) return null;

    final points = <LatLng>[];
    for (final item in rawCoords) {
      if (item is List && item.length >= 2) {
        final lng = (item[0] as num?)?.toDouble();
        final lat = (item[1] as num?)?.toDouble();
        if (lat != null && lng != null) {
          points.add(LatLng(lat, lng));
        }
      }
    }
    if (points.length < 2) return null;

    final distanceKm = (json['distanceKm'] as num?)?.toDouble() ??
        (((json['distanceMeters'] as num?)?.toDouble() ?? 0.0) / 1000.0);
    final durationMinutes = (json['durationMinutes'] as num?)?.round() ??
        (((json['durationSeconds'] as num?)?.toDouble() ?? 0.0) / 60.0).round();

    return DirectionsResult(
      points: points,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes < 1 ? 1 : durationMinutes,
    );
  }

  Future<DirectionsResult?> fetchDirections({
    required LatLng origin,
    required LatLng destination,
  }) async {
    try {
      final uri = Uri.parse('$_mapsBaseUrl/routing/directions').replace(
        queryParameters: {
          'originLat': origin.latitude.toString(),
          'originLng': origin.longitude.toString(),
          'destLat': destination.latitude.toString(),
          'destLng': destination.longitude.toString(),
        },
      );

      final response = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 8));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return parseDirectionsJson(decoded);
        }
      }
    } catch (e) {
      debugPrint('[OBCrew Routing] fetchDirections failed: $e');
    }
    return null;
  }
}
