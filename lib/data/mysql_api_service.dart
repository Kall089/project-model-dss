import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/topsis_result.dart';
import '../models/tps_alternative.dart';

class ShiftInfo {
  final int id;
  final String tanggal;
  final String shift;
  final String petugas;
  final String catatan;

  const ShiftInfo({
    required this.id,
    required this.tanggal,
    required this.shift,
    required this.petugas,
    required this.catatan,
  });

  factory ShiftInfo.fromJson(Map<String, dynamic> json) {
    return ShiftInfo(
      id: (json['id'] as num).toInt(),
      tanggal: (json['tanggal'] ?? '').toString(),
      shift: (json['shift'] ?? 'pagi').toString(),
      petugas: (json['petugas'] ?? '').toString(),
      catatan: (json['catatan'] ?? '').toString(),
    );
  }

  String get shiftCapitalized =>
      shift.isEmpty ? shift : '${shift[0].toUpperCase()}${shift.substring(1)}';

  String get shortLabel {
    final parts = tanggal.split('-');
    if (parts.length == 3) {
      const months = [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      final m = int.tryParse(parts[1]) ?? 0;
      final d = int.tryParse(parts[2]) ?? 0;
      if (m >= 1 && m <= 12 && d > 0) {
        return '$d ${months[m]} · $shiftCapitalized';
      }
    }
    return '$tanggal · $shiftCapitalized';
  }
}

class MysqlBootstrapData {
  final String database;
  final ShiftInfo activeShift;
  final List<ShiftInfo> shifts;
  final List<TpsAlternative> tps;
  final List<double> ahpPairs;
  final Map<String, int> counts;

  const MysqlBootstrapData({
    required this.database,
    required this.activeShift,
    required this.shifts,
    required this.tps,
    required this.ahpPairs,
    required this.counts,
  });
}

class MysqlTableData {
  final String table;
  final List<Map<String, dynamic>> rows;

  const MysqlTableData({required this.table, required this.rows});
}

class MysqlApiService {
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:3000',
  );

  final String baseUrl;
  final http.Client _client;

  MysqlApiService({
    this.baseUrl = defaultBaseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$base$path').replace(queryParameters: query);
  }

  Future<MysqlBootstrapData> fetchBootstrap({int? shiftId}) async {
    final res = await _client
        .get(
          _uri(
            '/api/bootstrap',
            shiftId != null ? {'shiftId': '$shiftId'} : null,
          ),
        )
        .timeout(const Duration(milliseconds: 1600));

    if (res.statusCode != 200) {
      throw StateError('HTTP ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data['ok'] != true) {
      throw StateError((data['error'] ?? 'Gagal memuat MySQL').toString());
    }

    final rawShifts = (data['shifts'] as List<dynamic>? ?? const []);
    final shifts = rawShifts
        .map((e) => ShiftInfo.fromJson(e as Map<String, dynamic>))
        .toList();
    final activeShift = ShiftInfo.fromJson(
      data['activeShift'] as Map<String, dynamic>,
    );

    final rawTps = (data['tps'] as List<dynamic>? ?? const []);
    final tps = rawTps.map((raw) {
      final m = raw as Map<String, dynamic>;
      return TpsAlternative(
        id: m['id'].toString(),
        name: m['nama'].toString(),
        description: (m['kawasan'] ?? '').toString(),
        isCampusArea: m['zona'] == 'kampus',
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        c1Volume: (m['volume_persen'] as num).toDouble(),
        c2Density: (m['kepadatan'] as num).toDouble(),
        c3Distance: (m['jarak_km'] as num).toDouble(),
        c4Congestion: (m['aksesibilitas'] as num).toDouble(),
      );
    }).toList();

    final rawPairs = (data['ahpPairs'] as List<dynamic>? ?? const []);
    final ahpPairs = rawPairs.map((e) => (e as num).toDouble()).toList();

    final rawCounts = (data['counts'] as Map<String, dynamic>? ?? const {});
    final counts = <String, int>{
      for (final entry in rawCounts.entries)
        entry.key: (entry.value as num).toInt(),
    };

    return MysqlBootstrapData(
      database: (data['database'] ?? 'dss_sampah_jatinangor').toString(),
      activeShift: activeShift,
      shifts: shifts,
      tps: tps,
      ahpPairs: ahpPairs,
      counts: counts,
    );
  }

  Future<void> upsertTps(TpsAlternative tps, {int? shiftId}) async {
    final res = await _client
        .put(
          _uri('/api/tps/${tps.id}'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': tps.name,
            'description': tps.description,
            'isCampusArea': tps.isCampusArea,
            'latitude': tps.latitude,
            'longitude': tps.longitude,
            'c1Volume': tps.c1Volume,
            'c2Density': tps.c2Density,
            'c3Distance': tps.c3Distance,
            'c4Congestion': tps.c4Congestion,
            if (shiftId != null) 'shiftId': shiftId,
          }),
        )
        .timeout(const Duration(milliseconds: 2500));
    if (res.statusCode != 200) {
      throw StateError('Gagal menyimpan TPS ke MySQL (${res.statusCode}).');
    }
  }

  Future<void> bulkSyncTps(
    List<TpsAlternative> items, {
    bool replaceAll = false,
    int? shiftId,
  }) async {
    final res = await _client
        .post(
          _uri('/api/tps/bulk'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'replaceAll': replaceAll,
            if (shiftId != null) 'shiftId': shiftId,
            'items': [
              for (final t in items)
                {
                  'id': t.id,
                  'name': t.name,
                  'description': t.description,
                  'isCampusArea': t.isCampusArea,
                  'latitude': t.latitude,
                  'longitude': t.longitude,
                  'c1Volume': t.c1Volume,
                  'c2Density': t.c2Density,
                  'c3Distance': t.c3Distance,
                  'c4Congestion': t.c4Congestion,
                },
            ],
          }),
        )
        .timeout(const Duration(milliseconds: 3000));
    if (res.statusCode != 200) {
      throw StateError('Gagal sinkronisasi massal ke MySQL.');
    }
  }

  Future<void> deleteTps(String id) async {
    await _client
        .delete(_uri('/api/tps/$id'))
        .timeout(const Duration(milliseconds: 2000));
  }

  Future<void> saveAhpPairs(List<double> pairs) async {
    await _client
        .put(
          _uri('/api/ahp'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'pairs': pairs}),
        )
        .timeout(const Duration(milliseconds: 2000));
  }

  Future<void> saveRankingSession({
    int? shiftId,
    required bool includeExtended,
    required List<double> weights,
    required double cr,
    required List<RankedAlternative> ranked,
  }) async {
    await _client
        .post(
          _uri('/api/rankings'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            if (shiftId != null) 'shiftId': shiftId,
            'cakupan': includeExtended ? 'semua' : 'jurnal',
            'weights': weights,
            'cr': cr,
            'ranked': [
              for (final r in ranked)
                {
                  'id': r.alternative.id,
                  'dPlus': r.distancePositive,
                  'dMinus': r.distanceNegative,
                  'score': r.preferenceScore,
                  'rank': r.rank,
                },
            ],
          }),
        )
        .timeout(const Duration(milliseconds: 2500));
  }

  Future<void> resetDatabase() async {
    final res = await _client
        .post(_uri('/api/reset'))
        .timeout(const Duration(milliseconds: 4000));
    if (res.statusCode != 200) {
      throw StateError('Gagal mereset basis data MySQL.');
    }
  }

  Future<MysqlTableData> fetchTableRows(String tableName) async {
    final res = await _client
        .get(_uri('/api/tables/$tableName'))
        .timeout(const Duration(milliseconds: 2500));
    if (res.statusCode != 200) {
      throw StateError('HTTP ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final rawRows = (data['rows'] as List<dynamic>? ?? const []);
    return MysqlTableData(
      table: (data['table'] ?? tableName).toString(),
      rows: [
        for (final r in rawRows) Map<String, dynamic>.from(r as Map),
      ],
    );
  }
}
