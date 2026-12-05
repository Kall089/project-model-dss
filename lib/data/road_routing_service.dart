import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../core/config/map_config.dart';
import '../models/tps_alternative.dart';
import 'road_routes_data.dart';
import 'scenarios.dart';

class RoadRoutingService {
  RoadRoutingService._();

  static final Map<String, List<LatLng>> _cache = {};

  static void clearCache() => _cache.clear();

  static List<LatLng>? getInstantRoute(TpsAlternative tps) {
    final start = Scenarios.resolveCoordinates(tps);
    if (start == null) return null;

    final providerPrefix = MapConfig.hasApiKey ? 'gmaps' : 'osrm';
    final key =
        '$providerPrefix:${start.latitude.toStringAsFixed(5)},${start.longitude.toStringAsFixed(5)}';
    if (_cache.containsKey(key)) return _cache[key];

    if (!MapConfig.hasApiKey) {
      final pre = RoadRoutesData.precomputedRoutes[tps.id.toUpperCase()];
      if (pre != null) {
        final defaultPt = _defaultCoordForId(tps.id);
        if (defaultPt != null &&
            (defaultPt.latitude - start.latitude).abs() < 0.0005 &&
            (defaultPt.longitude - start.longitude).abs() < 0.0005) {
          return pre;
        }
      }
    }
    return null;
  }

  static LatLng? _defaultCoordForId(String id) {
    switch (id.toUpperCase()) {
      case 'A1':
        return const LatLng(-6.9346, 107.7765);
      case 'A2':
        return const LatLng(-6.9387, 107.7786);
      case 'A3':
        return const LatLng(-6.9472, 107.7718);
      case 'A4':
        return const LatLng(-6.9382, 107.7720);
      default:
        return null;
    }
  }

  static Future<List<LatLng>> fetchDrivingRoute(TpsAlternative tps) async {
    final instant = getInstantRoute(tps);
    if (instant != null) return instant;

    final start = Scenarios.resolveCoordinates(tps);
    if (start == null) return const [];

    const dest = Scenarios.tpaExitPoint;
    final apiKey = MapConfig.activeApiKey;

    if (apiKey.isNotEmpty) {
      final gKey =
          'gmaps:${start.latitude.toStringAsFixed(5)},${start.longitude.toStringAsFixed(5)}';
      final googlePts = await _fetchFromGoogleDirections(start, dest, apiKey);
      if (googlePts != null && googlePts.length >= 2) {
        _cache[gKey] = googlePts;
        return googlePts;
      }
    }

    final pre = RoadRoutesData.precomputedRoutes[tps.id.toUpperCase()];
    final defaultPt = _defaultCoordForId(tps.id);
    if (pre != null &&
        defaultPt != null &&
        (defaultPt.latitude - start.latitude).abs() < 0.0005 &&
        (defaultPt.longitude - start.longitude).abs() < 0.0005) {
      return pre;
    }

    final oKey =
        'osrm:${start.latitude.toStringAsFixed(5)},${start.longitude.toStringAsFixed(5)}';
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${start.longitude},${start.latitude};${dest.longitude},${dest.latitude}'
      '?overview=full&geometries=geojson',
    );

    try {
      final res = await http.get(url, headers: {
        'User-Agent': 'JatinangorWasteDSS/1.0'
      }).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final routes = body['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final geom = (routes.first as Map<String, dynamic>)['geometry']
              as Map<String, dynamic>;
          final coords = geom['coordinates'] as List<dynamic>;
          final pts = <LatLng>[
            start,
            ...coords.map((c) {
              final pair = c as List<dynamic>;
              return LatLng(
                (pair[1] as num).toDouble(),
                (pair[0] as num).toDouble(),
              );
            }),
          ];
          _cache[oKey] = pts;
          return pts;
        }
      }
    } catch (_) {}

    final fallback = RoadRoutesData.precomputedRoutes['A1'] ?? const [];
    return [start, ...fallback.skip(4)];
  }

  static Future<double> fetchDrivingDistanceKm(LatLng origin) async {
    const dest = Scenarios.tpaExitPoint;
    const trunkToTpaKm = 3.5;
    final apiKey = MapConfig.activeApiKey;

    if (apiKey.isNotEmpty) {
      try {
        final v2Res = await http
            .post(
              Uri.parse(
                'https://routes.googleapis.com/directions/v2:computeRoutes',
              ),
              headers: {
                'Content-Type': 'application/json',
                'X-Goog-Api-Key': apiKey,
                'X-Goog-FieldMask': 'routes.distanceMeters',
              },
              body: jsonEncode({
                'origin': {
                  'location': {
                    'latLng': {
                      'latitude': origin.latitude,
                      'longitude': origin.longitude,
                    },
                  },
                },
                'destination': {
                  'location': {
                    'latLng': {
                      'latitude': dest.latitude,
                      'longitude': dest.longitude,
                    },
                  },
                },
                'travelMode': 'DRIVE',
              }),
            )
            .timeout(const Duration(seconds: 5));
        if (v2Res.statusCode == 200) {
          final data = jsonDecode(v2Res.body) as Map<String, dynamic>;
          final routes = data['routes'] as List<dynamic>?;
          if (routes != null && routes.isNotEmpty) {
            final meters =
                (routes.first as Map<String, dynamic>)['distanceMeters'] as num?;
            if (meters != null && meters > 0) {
              final km = (meters.toDouble() / 1000.0) + trunkToTpaKm;
              return double.parse(km.clamp(1.0, 50.0).toStringAsFixed(1));
            }
          }
        }
      } catch (_) {}
    }

    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${origin.longitude},${origin.latitude};${dest.longitude},${dest.latitude}'
        '?overview=false',
      );
      final res = await http
          .get(url, headers: const {'User-Agent': 'JatinangorWasteDSS/1.0'})
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final routes = body['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final dist =
              (routes.first as Map<String, dynamic>)['distance'] as num?;
          if (dist != null && dist > 0) {
            final km = (dist.toDouble() / 1000.0) + trunkToTpaKm;
            return double.parse(km.clamp(1.0, 50.0).toStringAsFixed(1));
          }
        }
      }
    } catch (_) {}

    const distanceCalc = Distance();
    final straightKm = distanceCalc.as(LengthUnit.Kilometer, origin, dest);
    final estimated = (straightKm * 1.35) + trunkToTpaKm;
    return double.parse(estimated.clamp(1.0, 50.0).toStringAsFixed(1));
  }

  static Future<List<LatLng>?> _fetchFromGoogleDirections(
    LatLng origin,
    LatLng destination,
    String apiKey,
  ) async {
    try {
      final v2Res = await http
          .post(
            Uri.parse(
              'https://routes.googleapis.com/directions/v2:computeRoutes',
            ),
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': apiKey,
              'X-Goog-FieldMask': 'routes.polyline.encodedPolyline',
            },
            body: jsonEncode({
              'origin': {
                'location': {
                  'latLng': {
                    'latitude': origin.latitude,
                    'longitude': origin.longitude,
                  },
                },
              },
              'destination': {
                'location': {
                  'latLng': {
                    'latitude': destination.latitude,
                    'longitude': destination.longitude,
                  },
                },
              },
              'travelMode': 'DRIVE',
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (v2Res.statusCode == 200) {
        final v2Data = jsonDecode(v2Res.body) as Map<String, dynamic>;
        final v2Routes = v2Data['routes'] as List<dynamic>?;
        if (v2Routes != null && v2Routes.isNotEmpty) {
          final polyObj = (v2Routes.first as Map<String, dynamic>)['polyline']
              as Map<String, dynamic>?;
          final encoded = polyObj?['encodedPolyline'] as String?;
          if (encoded != null && encoded.isNotEmpty) {
            final decoded = decodeEncodedPolyline(encoded);
            if (decoded.isNotEmpty) return [origin, ...decoded];
          }
        }
      }
    } catch (_) {}

    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/directions/json',
      {
        'origin': '${origin.latitude},${origin.longitude}',
        'destination': '${destination.latitude},${destination.longitude}',
        'mode': 'driving',
        'language': 'id',
        'region': 'id',
        'key': apiKey,
      },
    );

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return null;

      final routes = data['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;
      final poly = (routes.first as Map<String, dynamic>)['overview_polyline']
          as Map<String, dynamic>?;
      final encoded = poly?['points'] as String?;
      if (encoded == null || encoded.isEmpty) return null;

      final decoded = decodeEncodedPolyline(encoded);
      return decoded.isNotEmpty ? [origin, ...decoded] : null;
    } catch (_) {
      return null;
    }
  }

  static List<LatLng> decodeEncodedPolyline(String encoded) {
    final points = <LatLng>[];
    int index = 0;
    final len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < len);
      final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        if (index >= len) break;
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < len);
      final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }
}
