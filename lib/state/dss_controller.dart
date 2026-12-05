import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mysql_api_service.dart';
import '../data/scenarios.dart';
import '../data/tps_csv.dart';
import '../engine/ahp_engine.dart';
import '../engine/topsis_engine.dart';
import '../models/ahp_result.dart';
import '../models/criteria_model.dart';
import '../models/topsis_result.dart';
import '../models/tps_alternative.dart';

class AhpSuggestion {
  final int pairIndex;
  final String pairLabel;
  final String currentText;
  final String suggestedText;
  final double suggestedValue;

  const AhpSuggestion({
    required this.pairIndex,
    required this.pairLabel,
    required this.currentText,
    required this.suggestedText,
    required this.suggestedValue,
  });
}

class DssController extends ChangeNotifier {
  int _currentTab = 0;
  int _analysisSubTab = 0;

  bool? _includeExtended;

  static const _storageKey = 'tps.dataset.v5';
  SharedPreferencesAsync? _storage;
  MysqlApiService? _api;
  bool? _mysqlConnected;
  String? _mysqlDatabaseName;
  Map<String, int>? _mysqlCounts;
  List<ShiftInfo>? _shifts;
  ShiftInfo? _activeShift;

  final List<TpsAlternative>? _defaults;
  List<TpsAlternative>? _baseTps;
  Future<void>? _pendingWrite;

  static const List<TpsAlternative> _builtinFallbackDefaults = [
    TpsAlternative(
      id: 'A1',
      name: 'TPS Area Ciseke',
      description: 'Klaster Indekos Ciseke, Cikeruh',
      isCampusArea: true,
      latitude: -6.9346,
      longitude: 107.7765,
      c1Volume: 95,
      c2Density: 5,
      c3Distance: 6.5,
      c4Congestion: 5,
    ),
    TpsAlternative(
      id: 'A2',
      name: 'TPS Area Hegarmanah',
      description: 'Klaster Indekos Jl. Hegarmanah',
      isCampusArea: true,
      latitude: -6.9387,
      longitude: 107.7786,
      c1Volume: 90,
      c2Density: 5,
      c3Distance: 8.0,
      c4Congestion: 5,
    ),
    TpsAlternative(
      id: 'A3',
      name: 'TPS Area Sayang',
      description: 'Klaster Permukiman Desa Sayang',
      isCampusArea: false,
      latitude: -6.9472,
      longitude: 107.7718,
      c1Volume: 65,
      c2Density: 3,
      c3Distance: 4.5,
      c4Congestion: 3,
    ),
    TpsAlternative(
      id: 'A4',
      name: 'TPS Area Cikeruh',
      description: 'Dusun Cikeruh, Jl. Kol. Ahmad Syam',
      isCampusArea: false,
      latitude: -6.9382,
      longitude: 107.7720,
      c1Volume: 58,
      c2Density: 3,
      c3Distance: 7.2,
      c4Congestion: 3,
    ),
    TpsAlternative(
      id: 'A5',
      name: 'TPS Pasar Sehat',
      description: 'Pasar Sehat Jatinangor, Cikeruh',
      isCampusArea: false,
      latitude: -6.9318,
      longitude: 107.7728,
      c1Volume: 82,
      c2Density: 4,
      c3Distance: 5.4,
      c4Congestion: 4,
    ),
    TpsAlternative(
      id: 'A6',
      name: 'TPS Area Cibeusi',
      description: 'Kawasan Kos Cibeusi & GKPN',
      isCampusArea: true,
      latitude: -6.9410,
      longitude: 107.7680,
      c1Volume: 86,
      c2Density: 5,
      c3Distance: 7.8,
      c4Congestion: 4,
    ),
    TpsAlternative(
      id: 'A7',
      name: 'TPS Area Caringin',
      description: 'Desa Caringin, Akses Utara Unpad',
      isCampusArea: true,
      latitude: -6.9262,
      longitude: 107.7695,
      c1Volume: 74,
      c2Density: 4,
      c3Distance: 6.1,
      c4Congestion: 3,
    ),
    TpsAlternative(
      id: 'A8',
      name: 'TPS Area Jatiroke',
      description: 'Permukiman Desa Jatiroke',
      isCampusArea: false,
      latitude: -6.9335,
      longitude: 107.7615,
      c1Volume: 52,
      c2Density: 3,
      c3Distance: 8.6,
      c4Congestion: 2,
    ),
    TpsAlternative(
      id: 'A9',
      name: 'TPS Area Cileles',
      description: 'Desa Cileles, Barat Jatinangor',
      isCampusArea: false,
      latitude: -6.9478,
      longitude: 107.7585,
      c1Volume: 49,
      c2Density: 2,
      c3Distance: 9.4,
      c4Congestion: 2,
    ),
    TpsAlternative(
      id: 'A10',
      name: 'TPS Area Mekargalih',
      description: 'Permukiman Desa Mekargalih',
      isCampusArea: false,
      latitude: -6.9455,
      longitude: 107.7868,
      c1Volume: 61,
      c2Density: 3,
      c3Distance: 5.1,
      c4Congestion: 2,
    ),
  ];

  List<double> _ahpPairs = List<double>.from(Scenarios.defaultAhpPairs);
  late AhpResult _ahpResult;
  List<double> _activeValidWeights = [];

  late TopsisResult _topsisResult;

  List<double> _sensitivityWeights = [];
  late TopsisResult _sensitivityTopsisResult;

  DssController._(
    this._storage,
    this._api,
    this._defaults,
    this._baseTps,
    this._includeExtended, {
    bool mysqlConnected = false,
    String? mysqlDatabaseName,
    Map<String, int>? mysqlCounts,
    List<ShiftInfo>? shifts,
    ShiftInfo? activeShift,
    List<double>? initialAhpPairs,
  })  : _mysqlConnected = mysqlConnected,
        _mysqlDatabaseName = mysqlDatabaseName,
        _mysqlCounts = mysqlCounts,
        _shifts = shifts,
        _activeShift = activeShift {
    if (initialAhpPairs != null && initialAhpPairs.length == 6) {
      _ahpPairs = List<double>.from(initialAhpPairs);
    }
    _recalculateAll(syncSensitivityToAhp: true);
  }

  static Future<DssController> load({
    SharedPreferencesAsync? storage,
    MysqlApiService? api,
  }) async {
    final prefs = storage ?? SharedPreferencesAsync();
    final defaults = TpsCsv.decode(
      await rootBundle.loadString(TpsCsv.dummyAsset),
    );

    bool savedExtended = false;
    List<TpsAlternative>? savedList;
    final saved = await prefs.getString(_storageKey);
    if (saved != null) {
      try {
        final snapshot = jsonDecode(saved) as Map<String, dynamic>;
        savedList = TpsCsv.decode(snapshot['csv'] as String);
        savedExtended = (snapshot['extended'] as bool?) ?? false;
      } catch (_) {}
    }

    final shouldTryMysql = api != null || storage == null;
    final apiClient = shouldTryMysql ? (api ?? MysqlApiService()) : null;

    if (apiClient != null) {
      try {
        final boot = await apiClient.fetchBootstrap();
        if (boot.tps.length >= 2) {
          await prefs.setString(
            _storageKey,
            jsonEncode({
              'csv': TpsCsv.encodeStorage(boot.tps),
              'extended': savedExtended,
            }),
          );
          return DssController._(
            prefs,
            apiClient,
            defaults,
            boot.tps,
            savedExtended,
            mysqlConnected: true,
            mysqlDatabaseName: boot.database,
            mysqlCounts: boot.counts,
            shifts: boot.shifts,
            activeShift: boot.activeShift,
            initialAhpPairs: boot.ahpPairs,
          );
        }
      } catch (_) {}
    }

    return DssController._(
      prefs,
      apiClient,
      defaults,
      savedList ?? List<TpsAlternative>.from(defaults),
      savedExtended,
    );
  }

  static String formatSaaty(double val) {
    for (final entry in Scenarios.saatyScaleOptions) {
      if ((entry.value - val).abs() < 0.015) return entry.key;
    }
    return val.toStringAsFixed(2);
  }

  int get currentTab => _currentTab;
  int get analysisSubTab => _analysisSubTab;
  List<CriteriaModel> get criteria => CriteriaModel.defaultCriteria;

  bool get includeExtended => _includeExtended ??= false;
  bool get isMysqlConnected => _mysqlConnected ??= false;
  String get mysqlDatabaseName =>
      _mysqlDatabaseName ?? 'dss_sampah_jatinangor';
  String get apiBaseUrl =>
      (_api ??= MysqlApiService()).baseUrl;
  Map<String, int> get mysqlCounts =>
      Map.unmodifiable(_mysqlCounts ?? const <String, int>{});
  List<ShiftInfo> get shifts =>
      List.unmodifiable(_shifts ?? const <ShiftInfo>[]);
  ShiftInfo? get activeShift => _activeShift;
  int get totalStoredTpsCount => _safeBaseTps.length;

  List<TpsAlternative> get _safeBaseTps =>
      _baseTps ??= List<TpsAlternative>.from(
        _defaults ?? _builtinFallbackDefaults,
      );

  bool _visible(TpsAlternative tps) =>
      includeExtended || Scenarios.isJournalCluster(tps.id);

  List<TpsAlternative> get baseAlternatives =>
      List.unmodifiable(_safeBaseTps.where(_visible));

  TpsAlternative? baseAlternativeById(String id) {
    for (final t in _safeBaseTps) {
      if (t.id == id) return t;
    }
    return null;
  }

  List<TpsAlternative> get alternatives =>
      List.unmodifiable(_safeBaseTps.where(_visible));

  List<double> get ahpPairs => List.unmodifiable(_ahpPairs);
  AhpResult get ahpResult => _ahpResult;
  List<double> get activeValidWeights => List.unmodifiable(_activeValidWeights);
  TopsisResult get topsisResult => _topsisResult;

  List<double> get sensitivityWeights => List.unmodifiable(_sensitivityWeights);
  TopsisResult get sensitivityTopsisResult => _sensitivityTopsisResult;

  double get averageVolume {
    final list = alternatives;
    if (list.isEmpty) return 0.0;
    return list.fold<double>(0.0, (s, e) => s + e.c1Volume) / list.length;
  }

  int get criticalCount =>
      alternatives.where((e) => e.c1Volume >= 80.0).length;

  void setTab(int index, {int? analysisTab}) {
    _currentTab = index.clamp(0, 3);
    if (analysisTab != null) {
      _analysisSubTab = analysisTab.clamp(0, 2);
    }
    notifyListeners();
  }

  void setAnalysisSubTab(int index) {
    _analysisSubTab = index.clamp(0, 2);
    notifyListeners();
  }

  void _recalculateAll({bool syncSensitivityToAhp = false}) {
    final matrix = AhpEngine.buildMatrixFromPairs(_ahpPairs);
    _ahpResult = AhpEngine.calculate(matrix);

    if (_ahpResult.isValid || _activeValidWeights.isEmpty) {
      _activeValidWeights = List<double>.from(_ahpResult.weights);
    }

    final currentAlts = alternatives;
    _topsisResult = TopsisEngine.calculate(
      alternatives: currentAlts,
      weights: _activeValidWeights,
    );
    if (syncSensitivityToAhp || _sensitivityWeights.isEmpty) {
      _sensitivityWeights = List<double>.from(_activeValidWeights);
    }
    _sensitivityTopsisResult = TopsisEngine.calculate(
      alternatives: currentAlts,
      weights: _sensitivityWeights,
    );

    notifyListeners();
  }

  void _fireAndForgetMysql(Future<void> Function(MysqlApiService api) action) {
    final api = _api;
    if (!isMysqlConnected || api == null) return;
    unawaited(
      action(api).then((_) async {
        await api.saveRankingSession(
          shiftId: _activeShift?.id,
          includeExtended: includeExtended,
          weights: _activeValidWeights,
          cr: _ahpResult.cr,
          ranked: _topsisResult.rankedAlternative,
        );
      }).catchError((Object _) {
        _mysqlConnected = false;
        notifyListeners();
      }),
    );
  }

  Future<bool> reconnectMysql() async {
    final api = _api ??= MysqlApiService();
    try {
      final boot = await api.fetchBootstrap(shiftId: _activeShift?.id);
      _mysqlConnected = true;
      _mysqlDatabaseName = boot.database;
      _mysqlCounts = boot.counts;
      _shifts = boot.shifts;
      _activeShift = boot.activeShift;
      if (boot.tps.length >= 2) {
        _baseTps = boot.tps;
      }
      if (boot.ahpPairs.length == 6) {
        _ahpPairs = boot.ahpPairs;
      }
      final prefs = _storage ??= SharedPreferencesAsync();
      await prefs.setString(
        _storageKey,
        jsonEncode({
          'csv': TpsCsv.encodeStorage(_safeBaseTps),
          'extended': includeExtended,
        }),
      );
      _recalculateAll(syncSensitivityToAhp: true);
      return true;
    } catch (_) {
      _mysqlConnected = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> selectShift(int shiftId) async {
    final api = _api ??= MysqlApiService();
    final boot = await api.fetchBootstrap(shiftId: shiftId);
    _mysqlConnected = true;
    _mysqlDatabaseName = boot.database;
    _mysqlCounts = boot.counts;
    _shifts = boot.shifts;
    _activeShift = boot.activeShift;
    if (boot.tps.length >= 2) {
      _baseTps = boot.tps;
    }
    final prefs = _storage ??= SharedPreferencesAsync();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'csv': TpsCsv.encodeStorage(_safeBaseTps),
        'extended': includeExtended,
      }),
    );
    _recalculateAll();
  }

  Future<MysqlTableData> fetchMysqlTable(String tableName) {
    final api = _api ??= MysqlApiService();
    return api.fetchTableRows(tableName);
  }

  Future<void> _changeData(
    List<TpsAlternative> Function(List<TpsAlternative> current) edit, {
    bool? includeExtended,
  }) {
    final prevWrite = _pendingWrite ?? Future<void>.value();
    final change = prevWrite.then((_) async {
      final updatedList = edit(List<TpsAlternative>.from(_safeBaseTps));
      final extended = includeExtended ?? this.includeExtended;
      final prefs = _storage ??= SharedPreferencesAsync();
      await prefs.setString(
        _storageKey,
        jsonEncode({
          'csv': TpsCsv.encodeStorage(updatedList),
          'extended': extended,
        }),
      );
      _baseTps = updatedList;
      _includeExtended = extended;
      _recalculateAll();
    });
    _pendingWrite =
        change.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return change;
  }

  Future<void> toggleExtendedDataset(bool value) async {
    await _changeData((cur) => cur, includeExtended: value);
    _fireAndForgetMysql((_) async {});
  }

  Future<void> randomizeCurrentScenario({int? seed}) async {
    await _changeData((cur) {
      final randomizedVisible = Scenarios.randomize(
        cur.where(_visible).toList(),
        seed: seed,
      );
      final byId = {for (final t in randomizedVisible) t.id: t};
      return [for (final t in cur) byId[t.id] ?? t];
    });
    _fireAndForgetMysql(
      (api) => api.bulkSyncTps(
        _safeBaseTps,
        shiftId: _activeShift?.id,
      ),
    );
  }

  Future<void> resetCurrentScenario() async {
    if (isMysqlConnected && _api != null) {
      try {
        await _api!.resetDatabase();
        _activeShift = null;
        _includeExtended = false;
        await reconnectMysql();
        return;
      } catch (_) {}
    }
    await _changeData(
      (_) => List<TpsAlternative>.from(_defaults ?? _builtinFallbackDefaults),
      includeExtended: false,
    );
  }

  int _nextAutoCodeNumber(Iterable<TpsAlternative> list) {
    var maxNum = 0;
    for (final t in list) {
      final match = RegExp(r'^A(\d+)$').firstMatch(t.id);
      final number = int.tryParse(match?.group(1) ?? '') ?? 0;
      if (number > maxNum) maxNum = number;
    }
    return maxNum + 1;
  }

  String suggestNextCode() => 'A${_nextAutoCodeNumber(_safeBaseTps)}';

  Future<void> importCsvAlternatives(
    List<TpsAlternative> imported, {
    bool replaceAll = false,
  }) async {
    if (imported.isEmpty) {
      throw const FormatException('Pilih berkas CSV berisi data TPS.');
    }
    final touchesExtended =
        imported.any((t) => !Scenarios.isJournalCluster(t.id));

    await _changeData(
      (cur) {
        if (replaceAll) {
          if (imported.length < 2) {
            throw const FormatException(
              'Ganti semua data membutuhkan minimal 2 baris TPS pada CSV.',
            );
          }
          final prevByName = {
            for (final old in cur) old.name.toLowerCase(): old,
            for (final old in cur) old.shortName.toLowerCase(): old,
          };
          return [
            for (var i = 0; i < imported.length; i++)
              _enrichWithPrevious(imported[i], prevByName, fallbackIndex: i + 1),
          ];
        }

        final next = List<TpsAlternative>.from(cur);
        var nextNum = _nextAutoCodeNumber(next);

        for (final raw in imported) {
          final matchIdx = next.indexWhere(
            (e) =>
                e.name.toLowerCase() == raw.name.toLowerCase() ||
                e.shortName.toLowerCase() == raw.shortName.toLowerCase() ||
                e.id == raw.id,
          );

          if (matchIdx >= 0) {
            final existing = next[matchIdx];
            next[matchIdx] = raw.copyWith(
              id: existing.id,
              description: raw.description.isEmpty
                  ? existing.description
                  : raw.description,
              latitude: raw.latitude ?? existing.latitude,
              longitude: raw.longitude ?? existing.longitude,
            );
          } else {
            var assignedId = raw.id;
            while (next.any((e) => e.id == assignedId)) {
              assignedId = 'A$nextNum';
              nextNum++;
            }
            next.add(raw.copyWith(id: assignedId));
          }
        }
        return next;
      },
      includeExtended: touchesExtended ? true : null,
    );

    _fireAndForgetMysql(
      (api) => api.bulkSyncTps(
        _safeBaseTps,
        replaceAll: replaceAll,
        shiftId: _activeShift?.id,
      ),
    );
  }

  TpsAlternative _enrichWithPrevious(
    TpsAlternative item,
    Map<String, TpsAlternative> prevByName, {
    required int fallbackIndex,
  }) {
    final prev = prevByName[item.name.toLowerCase()] ??
        prevByName[item.shortName.toLowerCase()];
    if (prev == null) return item;
    return item.copyWith(
      description:
          item.description.isEmpty ? prev.description : item.description,
      latitude: item.latitude ?? prev.latitude,
      longitude: item.longitude ?? prev.longitude,
    );
  }

  Future<void> upsertAlternative(
    TpsAlternative tps, {
    bool isNew = false,
  }) async {
    final touchesExtended = !Scenarios.isJournalCluster(tps.id);
    await _changeData(
      (cur) {
        final idx = cur.indexWhere((e) => e.id == tps.id);
        if (isNew && idx >= 0) {
          throw FormatException(
            'Kode ${tps.id} sudah digunakan. Gunakan kode lain untuk TPS baru.',
          );
        }
        if (idx >= 0) {
          cur[idx] = tps;
        } else {
          cur.add(tps);
        }
        return cur;
      },
      includeExtended: touchesExtended ? true : null,
    );

    _fireAndForgetMysql(
      (api) => api.upsertTps(tps, shiftId: _activeShift?.id),
    );
  }

  Future<void> removeAlternative(String id) async {
    await _changeData((cur) {
      if (cur.where(_visible).length > 2) {
        cur.removeWhere((e) => e.id == id);
      }
      return cur;
    });

    _fireAndForgetMysql((api) => api.deleteTps(id));
  }

  void updateAhpPair(int pairIndex, double newValue) {
    if (pairIndex < 0 || pairIndex >= _ahpPairs.length) {
      return;
    }
    _ahpPairs = List<double>.from(_ahpPairs)..[pairIndex] = newValue;
    _recalculateAll();
    _fireAndForgetMysql((api) => api.saveAhpPairs(_ahpPairs));
  }

  void resetAhpToPreset() {
    _ahpPairs = List<double>.from(Scenarios.defaultAhpPairs);
    _recalculateAll();
    _fireAndForgetMysql((api) => api.saveAhpPairs(_ahpPairs));
  }

  AhpSuggestion? get ahpSuggestion {
    if (_ahpResult.isValid) {
      return null;
    }

    double bestCr = _ahpResult.cr;
    int bestPairIdx = 0;
    double bestVal = _ahpPairs[0];

    for (int p = 0; p < _ahpPairs.length; p++) {
      for (final opt in Scenarios.saatyScaleOptions) {
        final trialPairs = List<double>.from(_ahpPairs)..[p] = opt.value;
        final trialRes =
            AhpEngine.calculate(AhpEngine.buildMatrixFromPairs(trialPairs));
        if (trialRes.cr < bestCr) {
          bestCr = trialRes.cr;
          bestPairIdx = p;
          bestVal = opt.value;
        }
      }
    }

    final (leftIdx, rightIdx) = Scenarios.defaultPairIndices[bestPairIdx];
    final label =
        '${Scenarios.shortCriteriaNames[leftIdx]} - ${Scenarios.shortCriteriaNames[rightIdx]}';

    return AhpSuggestion(
      pairIndex: bestPairIdx,
      pairLabel: label,
      currentText: formatSaaty(_ahpPairs[bestPairIdx]),
      suggestedText: formatSaaty(bestVal),
      suggestedValue: bestVal,
    );
  }

  void applyAhpSuggestion() {
    final sug = ahpSuggestion;
    if (sug != null) {
      updateAhpPair(sug.pairIndex, sug.suggestedValue);
    }
  }

  void updateSensitivityWeight(int index, double newWeight) {
    final clamped = newWeight.clamp(0.0, 1.0);
    final updated = List<double>.from(_sensitivityWeights);
    final n = updated.length;

    double otherSum = 0.0;
    for (int j = 0; j < n; j++) {
      if (j != index) {
        otherSum += updated[j];
      }
    }
    final remaining = 1.0 - clamped;
    updated[index] = clamped;

    if (otherSum > 1e-9) {
      for (int j = 0; j < n; j++) {
        if (j != index) {
          updated[j] = updated[j] * (remaining / otherSum);
        }
      }
    } else {
      final share = n > 1 ? remaining / (n - 1) : 0.0;
      for (int j = 0; j < n; j++) {
        if (j != index) {
          updated[j] = share;
        }
      }
    }

    _sensitivityWeights = updated;
    _sensitivityTopsisResult = TopsisEngine.calculate(
      alternatives: alternatives,
      weights: _sensitivityWeights,
    );
    notifyListeners();
  }

  void applySensitivityFocus(int focusIndex, {double focusWeight = 0.70}) {
    final n = criteria.length;
    final otherShare = (1.0 - focusWeight) / (n - 1);
    _sensitivityWeights = List<double>.generate(
      n,
      (j) => j == focusIndex ? focusWeight : otherShare,
    );
    _sensitivityTopsisResult = TopsisEngine.calculate(
      alternatives: alternatives,
      weights: _sensitivityWeights,
    );
    notifyListeners();
  }

  void applyEqualWeights() {
    final n = criteria.length;
    _sensitivityWeights = List<double>.filled(n, 1.0 / n);
    _sensitivityTopsisResult = TopsisEngine.calculate(
      alternatives: alternatives,
      weights: _sensitivityWeights,
    );
    notifyListeners();
  }

  void resetSensitivityToAhp() {
    _sensitivityWeights = List<double>.from(_activeValidWeights);
    _sensitivityTopsisResult = TopsisEngine.calculate(
      alternatives: alternatives,
      weights: _sensitivityWeights,
    );
    notifyListeners();
  }

  List<({double weightPct, String winnerId, String winnerShortName})>
      computeTurningPoints(int criterionIndex) {
    final results =
        <({double weightPct, String winnerId, String winnerShortName})>[];
    if (alternatives.isEmpty) return results;

    final base = _activeValidWeights;
    final n = base.length;
    double otherBaseSum = 0.0;
    for (int j = 0; j < n; j++) {
      if (j != criterionIndex) otherBaseSum += base[j];
    }

    for (int pct = 0; pct <= 100; pct += 10) {
      final w = pct / 100.0;
      final rem = 1.0 - w;
      final trialWeights = List<double>.generate(n, (j) {
        if (j == criterionIndex) return w;
        return otherBaseSum > 1e-9
            ? base[j] * (rem / otherBaseSum)
            : rem / (n - 1);
      });

      final res = TopsisEngine.calculate(
        alternatives: alternatives,
        weights: trialWeights,
      );
      final top = res.rankedAlternative.first.alternative;
      results.add((
        weightPct: pct.toDouble(),
        winnerId: top.id,
        winnerShortName: top.shortName,
      ));
    }
    return results;
  }

  String exportCurrentCsv() => TpsCsv.encodeUserCsv(baseAlternatives);

  String exportTpsCsv(String id) =>
      TpsCsv.encodeUserCsv(_safeBaseTps.where((t) => t.id == id));

  String exportMatrixReport() {
    final buf = StringBuffer();
    buf.writeln(
      '# Laporan Perhitungan AHP-TOPSIS — Prioritas Rute TPS Jatinangor',
    );
    buf.writeln(
      'Bobot AHP: ${_activeValidWeights.map((w) => w.toStringAsFixed(4)).join(" · ")} '
      '(CR ${_ahpResult.cr.toStringAsFixed(4)})',
    );
    buf.writeln('\n| Urutan | TPS | D+ | D- | Skor C* |');
    buf.writeln('| :---: | :--- | :---: | :---: | :---: |');
    for (final r in _topsisResult.rankedAlternative) {
      buf.writeln(
        '| #${r.rank} | ${r.alternative.id} ${r.alternative.shortName} '
        '| ${r.distancePositive.toStringAsFixed(4)} '
        '| ${r.distanceNegative.toStringAsFixed(4)} '
        '| ${r.preferenceScore.toStringAsFixed(4)} |',
      );
    }
    return buf.toString();
  }
}
