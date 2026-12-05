import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../core/config/map_config.dart';
import 'scenarios.dart';

class PlaceResult {
  final String name;
  final String address;
  final LatLng point;

  const PlaceResult({
    required this.name,
    required this.address,
    required this.point,
  });
}

class PlaceSearchService {
  PlaceSearchService._();

  static bool get usesGoogle => MapConfig.hasApiKey;

  static Future<List<PlaceResult>> search(String query) async {
    final q = query.trim();
    if (q.length < 3) return const [];

    List<PlaceResult>? found;
    if (usesGoogle) {
      found = await _searchGoogle(q);
    }
    found ??= await _searchNominatim(q);
    return found.where((r) => Scenarios.isInsideJatinangor(r.point)).toList();
  }

  static Future<String?> reverse(LatLng point) async {
    if (usesGoogle) {
      final google = await _reverseGoogle(point);
      if (google != null) return google;
    }
    return _reverseNominatim(point);
  }

  static Future<List<PlaceResult>?> _searchGoogle(String q) async {
    try {
      final res = await http
          .post(
            Uri.parse('https://places.googleapis.com/v1/places:searchText'),
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': MapConfig.activeApiKey,
              'X-Goog-FieldMask':
                  'places.displayName,places.formattedAddress,places.location',
            },
            body: jsonEncode({
              'textQuery': q,
              'languageCode': 'id',
              'regionCode': 'ID',
              'maxResultCount': 10,
              'locationRestriction': {
                'rectangle': {
                  'low': {
                    'latitude': Scenarios.boundsSouth,
                    'longitude': Scenarios.boundsWest,
                  },
                  'high': {
                    'latitude': Scenarios.boundsNorth,
                    'longitude': Scenarios.boundsEast,
                  },
                },
              },
            }),
          )
          .timeout(const Duration(seconds: 7));

      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final places = (data['places'] as List<dynamic>?) ?? const [];
      return places.map((p) {
        final m = p as Map<String, dynamic>;
        final loc = m['location'] as Map<String, dynamic>;
        final display = m['displayName'] as Map<String, dynamic>?;
        return PlaceResult(
          name: (display?['text'] as String?) ?? q,
          address: (m['formattedAddress'] as String?) ?? '',
          point: LatLng(
            (loc['latitude'] as num).toDouble(),
            (loc['longitude'] as num).toDouble(),
          ),
        );
      }).toList();
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _reverseGoogle(LatLng p) async {
    try {
      final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
        'latlng': '${p.latitude},${p.longitude}',
        'language': 'id',
        'key': MapConfig.activeApiKey,
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return null;
      final results = data['results'] as List<dynamic>;
      if (results.isEmpty) return null;
      return (results.first as Map<String, dynamic>)['formatted_address']
          as String?;
    } catch (_) {
      return null;
    }
  }

  static Future<List<PlaceResult>> _searchNominatim(String q) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': q,
      'format': 'jsonv2',
      'limit': '10',
      'countrycodes': 'id',
      'accept-language': 'id',
      'viewbox':
          '${Scenarios.boundsWest},${Scenarios.boundsNorth},${Scenarios.boundsEast},${Scenarios.boundsSouth}',
      'bounded': '1',
    });
    try {
      final res = await http.get(uri, headers: const {
        'User-Agent': 'JatinangorWasteDSS/1.0'
      }).timeout(const Duration(seconds: 7));
      if (res.statusCode != 200) return const [];
      final list = jsonDecode(res.body) as List<dynamic>;
      return list.map((e) {
        final m = e as Map<String, dynamic>;
        final display = (m['display_name'] as String?) ?? '';
        final name = (m['name'] as String?)?.trim();
        return PlaceResult(
          name:
              (name == null || name.isEmpty) ? display.split(',').first : name,
          address: display,
          point: LatLng(
            double.parse(m['lat'] as String),
            double.parse(m['lon'] as String),
          ),
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<String?> _reverseNominatim(LatLng p) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': '${p.latitude}',
      'lon': '${p.longitude}',
      'format': 'jsonv2',
      'zoom': '17',
      'accept-language': 'id',
    });
    try {
      final res = await http.get(uri, headers: const {
        'User-Agent': 'JatinangorWasteDSS/1.0'
      }).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final m = jsonDecode(res.body) as Map<String, dynamic>;
      return m['display_name'] as String?;
    } catch (_) {
      return null;
    }
  }
}
