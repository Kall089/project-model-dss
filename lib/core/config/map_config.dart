import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

enum BaseMapLayerStyle { roadmap, campusDetail, satellite }

class MapConfig {
  MapConfig._();

  static const String envGoogleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  static final ValueNotifier<String> apiKeyNotifier =
      ValueNotifier<String>(envGoogleMapsApiKey.trim());

  static final ValueNotifier<String?> googleTileSessionNotifier =
      ValueNotifier<String?>(null);

  static final ValueNotifier<BaseMapLayerStyle> mapStyleNotifier =
      ValueNotifier<BaseMapLayerStyle>(BaseMapLayerStyle.roadmap);

  static final ValueNotifier<String?> statusMessageNotifier =
      ValueNotifier<String?>(null);

  static final ValueNotifier<bool> statusIsErrorNotifier =
      ValueNotifier<bool>(false);

  static String get activeApiKey => apiKeyNotifier.value.trim();
  static bool get hasApiKey => activeApiKey.isNotEmpty;

  static String get tileUrl {
    final session = googleTileSessionNotifier.value;
    if (session != null) {
      return 'https://tile.googleapis.com/v1/2dtiles/{z}/{x}/{y}?session=$session&key=$activeApiKey';
    }
    switch (mapStyleNotifier.value) {
      case BaseMapLayerStyle.roadmap:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}';
      case BaseMapLayerStyle.campusDetail:
        return 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png';
      case BaseMapLayerStyle.satellite:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
    }
  }

  static String get tileAttribution {
    if (googleTileSessionNotifier.value != null) return '© Google';
    switch (mapStyleNotifier.value) {
      case BaseMapLayerStyle.roadmap:
        return '© Esri · OpenStreetMap';
      case BaseMapLayerStyle.campusDetail:
        return '© OpenStreetMap · HOT';
      case BaseMapLayerStyle.satellite:
        return '© Esri World Imagery';
    }
  }

  static Future<void> toggleMapStyle() async {
    switch (mapStyleNotifier.value) {
      case BaseMapLayerStyle.roadmap:
        mapStyleNotifier.value = BaseMapLayerStyle.campusDetail;
        break;
      case BaseMapLayerStyle.campusDetail:
        mapStyleNotifier.value = BaseMapLayerStyle.satellite;
        break;
      case BaseMapLayerStyle.satellite:
        mapStyleNotifier.value = BaseMapLayerStyle.roadmap;
        break;
    }
    if (hasApiKey) {
      await setGoogleMapsApiKey(activeApiKey);
    }
  }

  static Future<void> setGoogleMapsApiKey(String rawKey) async {
    final cleaned = rawKey.trim();
    apiKeyNotifier.value = cleaned;
    googleTileSessionNotifier.value = null;

    if (cleaned.isEmpty) {
      statusIsErrorNotifier.value = false;
      statusMessageNotifier.value = null;
      return;
    }

    statusIsErrorNotifier.value = false;
    statusMessageNotifier.value = 'Memverifikasi API Key ke server Google...';

    String? tileErrorReason;
    bool tilesOk = false;

    final isSat = mapStyleNotifier.value == BaseMapLayerStyle.satellite;
    final payload = isSat
        ? <String, dynamic>{
            'mapType': 'satellite',
            'language': 'id',
            'region': 'ID',
            'layerTypes': ['layerRoadmap'],
          }
        : <String, dynamic>{
            'mapType': 'roadmap',
            'language': 'id',
            'region': 'ID',
            'scale': 'scaleFactor2x',
            'highDpi': true,
          };

    try {
      final res = await http
          .post(
            Uri.parse(
              'https://tile.googleapis.com/v1/createSession?key=$cleaned',
            ),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final session = data['session'] as String?;
        if (session != null && session.isNotEmpty) {
          googleTileSessionNotifier.value = session;
          tilesOk = true;
        }
      } else {
        tileErrorReason = _extractGoogleError(res.body, res.statusCode);
      }
    } catch (_) {
      tileErrorReason = 'Gagal terhubung ke tile.googleapis.com';
    }

    bool routesOk = false;
    String? routeErrorReason;
    try {
      final rRes = await http
          .post(
            Uri.parse(
              'https://routes.googleapis.com/directions/v2:computeRoutes',
            ),
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': cleaned,
              'X-Goog-FieldMask': 'routes.distanceMeters',
            },
            body: jsonEncode(const {
              'origin': {
                'location': {
                  'latLng': {'latitude': -6.9346, 'longitude': 107.7765},
                },
              },
              'destination': {
                'location': {
                  'latLng': {'latitude': -6.9212, 'longitude': 107.7915},
                },
              },
              'travelMode': 'DRIVE',
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (rRes.statusCode == 200) {
        routesOk = true;
      } else {
        routeErrorReason = _extractGoogleError(rRes.body, rRes.statusCode);
      }
    } catch (_) {
      routeErrorReason = 'Gagal menghubungi routes.googleapis.com';
    }

    if (tilesOk && routesOk) {
      statusIsErrorNotifier.value = false;
      statusMessageNotifier.value =
          'Berhasil! Latar Peta Google Maps & Google Routes API aktif.';
    } else if (!tilesOk && routesOk) {
      statusIsErrorNotifier.value = true;
      statusMessageNotifier.value =
          'Google Routes API aktif, tetapi latar peta Google belum aktif (${tileErrorReason ?? "cek Map Tiles API"}). Pastikan "Map Tiles API" sudah di-Enable di Google Cloud.';
    } else if (tilesOk && !routesOk) {
      statusIsErrorNotifier.value = false;
      statusMessageNotifier.value =
          'Latar Peta Google Maps aktif! (Routes API: ${routeErrorReason ?? "belum aktif"}, rute memakai OSRM).';
    } else {
      statusIsErrorNotifier.value = true;
      statusMessageNotifier.value =
          'Ditolak Google Cloud: ${tileErrorReason ?? routeErrorReason ?? "API belum aktif / Billing belum ditautkan"}. Sementara memakai Peta Jalan Bersih Esri & rute OSRM.';
    }
  }

  static String _extractGoogleError(String rawBody, int code) {
    try {
      final decoded = jsonDecode(rawBody) as Map<String, dynamic>;
      final err = decoded['error'] as Map<String, dynamic>?;
      final msg = err?['message'] as String?;
      if (msg != null && msg.isNotEmpty) {
        if (msg.toLowerCase().contains('billing')) {
          return 'Akun Billing Google Cloud belum diaktifkan pada project ini';
        }
        if (msg.toLowerCase().contains('has not been used') ||
            msg.toLowerCase().contains('disabled')) {
          return 'API belum di-Enable di API Library';
        }
        return msg;
      }
    } catch (_) {}
    return 'HTTP $code';
  }
}
