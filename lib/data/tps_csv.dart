import 'package:csv/csv.dart';

import '../models/tps_alternative.dart';
import 'scenarios.dart';

class TpsCsv {
  static const dummyAsset = 'assets/data/tps_dummy.csv';
  static const exampleAsset = 'assets/data/contoh_tps_baru.csv';

  static const userFiveColumns = [
    'tps',
    'volume',
    'kepadatan',
    'jarak',
    'akses',
  ];

  static const _storageColumns = [
    'kode',
    'tps',
    'kawasan',
    'zona',
    'lat',
    'lon',
    'volume',
    'kepadatan',
    'jarak',
    'akses',
  ];

  static String _canonicalHeader(String raw) {
    final h = raw.trim().toLowerCase().replaceAll(' ', '_');
    return switch (h) {
      'tps' || 'nama' || 'nama_tps' => 'tps',
      'volume' || 'isi_bak' || 'c1' || 'volume_sampah' => 'volume',
      'kepadatan' || 'c2' || 'kepadatan_penduduk' => 'kepadatan',
      'jarak' || 'jarak_km' || 'c3' || 'jarak_tpa' => 'jarak',
      'akses' || 'kemacetan' || 'aksesibilitas' || 'c4' => 'akses',
      'kode' || 'id' => 'kode',
      'kawasan' || 'desa' || 'alamat' || 'deskripsi' => 'kawasan',
      'zona' || 'tipe_zona' => 'zona',
      'lat' || 'latitude' || 'lintang' => 'lat',
      'lon' || 'lng' || 'longitude' || 'bujur' => 'lon',
      _ => h,
    };
  }

  static List<List<dynamic>> _parseRecords(String source) {
    final trimmed = source.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Berkas CSV kosong.');
    }
    final firstLine = trimmed.split(RegExp(r'\r?\n')).first;
    final useSemicolon =
        ';'.allMatches(firstLine).length > ','.allMatches(firstLine).length;
    final codec = useSemicolon ? CsvCodec(fieldDelimiter: ';') : csv;
    return codec
        .decode(trimmed)
        .where(
          (row) => row.length != 1 || row.first.toString().trim().isNotEmpty,
        )
        .toList();
  }

  static List<TpsAlternative> decode(
    String source, {
    bool singleTps = false,
    int startingIndex = 1,
  }) {
    final records = _parseRecords(source);
    if (records.isEmpty) {
      throw const FormatException('Berkas CSV kosong.');
    }

    final rawFirst =
        records.first.map((v) => _canonicalHeader(v.toString())).toList();

    if (rawFirst.contains('kondisi')) {
      throw const FormatException(
        'Kolom "kondisi" tidak digunakan pada matriks keputusan jurnal. '
        'Gunakan 5 kolom murni: TPS, Volume, Kepadatan, Jarak, Aksesibilitas.',
      );
    }

    final hasHeader = rawFirst.any(userFiveColumns.contains);
    final List<String> columns;
    if (hasHeader) {
      columns = rawFirst;
    } else if (records.first.length == 5) {
      columns = userFiveColumns;
    } else if (records.first.length == _storageColumns.length) {
      columns = _storageColumns;
    } else {
      throw const FormatException(
        'Judul kolom tidak sesuai. Gunakan 5 kolom: TPS, Volume, Kepadatan, Jarak, Aksesibilitas.',
      );
    }

    if (!userFiveColumns.every(columns.contains) ||
        columns.toSet().length != columns.length) {
      throw const FormatException(
        'CSV wajib memuat 5 kolom utama: TPS, Volume, Kepadatan, Jarak, Aksesibilitas.',
      );
    }

    final result = <TpsAlternative>[];
    final seenCodes = <String>{};
    final seenNames = <String>{};
    var autoCounter = startingIndex;

    for (var i = hasHeader ? 1 : 0; i < records.length; i++) {
      final cells = records[i];
      Never invalid(String message) =>
          throw FormatException('Baris ${i + 1}: $message');

      if (cells.length != columns.length) {
        invalid('Jumlah kolom tidak sesuai (${cells.length}/${columns.length}).');
      }

      String value(String key) {
        final idx = columns.indexOf(key);
        if (idx < 0) return '';
        return cells[idx].toString().trim();
      }

      double number(
        String key,
        String displayLabel,
        num min,
        num max, {
        bool integer = false,
      }) {
        final raw = value(key).replaceAll('%', '').replaceAll(',', '.').trim();
        final n = double.tryParse(raw);
        if (n == null ||
            !n.isFinite ||
            n < min ||
            n > max ||
            (integer && n != n.truncateToDouble())) {
          invalid(
            '$displayLabel harus ${integer ? "bilangan bulat" : "angka"} antara $min dan $max.',
          );
        }
        return n;
      }

      final rawName = value('tps');
      if (rawName.isEmpty) {
        invalid('Nama TPS wajib diisi.');
      }

      var code = value('kode').toUpperCase();
      if (code.isEmpty) {
        while (seenCodes.contains('A$autoCounter')) {
          autoCounter++;
        }
        code = 'A$autoCounter';
        autoCounter++;
      }

      if (!seenCodes.add(code)) {
        invalid('Kode TPS $code duplikat dalam berkas CSV.');
      }
      if (!seenNames.add(rawName.toLowerCase())) {
        invalid('Nama "$rawName" ditulis lebih dari satu kali.');
      }

      final latStr = value('lat');
      final lonStr = value('lon');
      if (latStr.isEmpty != lonStr.isEmpty) {
        invalid('Isi kedua koordinat (lat & lon) atau kosongkan keduanya.');
      }

      double? lat =
          latStr.isEmpty ? null : number('lat', 'Lintang', -90, 90);
      double? lon =
          lonStr.isEmpty ? null : number('lon', 'Bujur', -180, 180);

      if (lat == null && lon == null && !columns.contains('lat')) {
        final known = Scenarios.knownCoordinatesForName(rawName);
        if (known != null) {
          lat = known.$1;
          lon = known.$2;
        }
      }

      final volume = number('volume', 'Volume', 0, 100);
      final density = number('kepadatan', 'Kepadatan', 1, 5, integer: true);
      final distance = number('jarak', 'Jarak', 0.5, 50);
      final access = number('akses', 'Akses', 1, 5, integer: true);
      final kawasan = value('kawasan');

      final rawZona = value('zona').toLowerCase();
      final bool isCampusArea = switch (rawZona) {
        'kampus' || 'kos' || 'mahasiswa' || '1' || 'true' => true,
        'warga' || 'permukiman' || 'umum' || '0' || 'false' => false,
        _ => Scenarios.inferCampusZone(
            name: rawName,
            description: kawasan,
            density: density,
          ),
      };

      final fullName = rawName.toLowerCase().startsWith('tps')
          ? rawName
          : 'TPS $rawName';

      result.add(
        TpsAlternative(
          id: code,
          name: fullName,
          description: kawasan,
          isCampusArea: isCampusArea,
          latitude: lat,
          longitude: lon,
          c1Volume: volume,
          c2Density: density,
          c3Distance: distance,
          c4Congestion: access,
        ),
      );

      if (singleTps && result.length > 1) {
        invalid(
          'Pilih berkas berisi satu TPS. Untuk banyak TPS gunakan tombol Impor CSV.',
        );
      }
    }

    if (result.isEmpty) {
      throw const FormatException(
        'CSV harus berisi minimal satu baris data TPS.',
      );
    }
    return result;
  }

  static String encodeUserCsv(Iterable<TpsAlternative> items) => csv.encode([
        const ['TPS', 'Volume', 'Kepadatan', 'Jarak', 'Aksesibilitas'],
        for (final tps in items)
          [
            tps.name,
            tps.c1Volume.round(),
            tps.c2Density.round(),
            tps.c3Distance,
            tps.c4Congestion.round(),
          ],
      ]);

  static String encodeStorage(Iterable<TpsAlternative> items) => csv.encode([
        _storageColumns,
        for (final tps in items)
          [
            tps.id,
            tps.name,
            tps.description,
            tps.isCampusArea ? 'kampus' : 'warga',
            tps.latitude,
            tps.longitude,
            tps.c1Volume,
            tps.c2Density,
            tps.c3Distance,
            tps.c4Congestion,
          ],
      ]);
}
