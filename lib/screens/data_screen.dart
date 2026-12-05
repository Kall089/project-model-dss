import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../data/tps_csv.dart';
import '../data/tps_csv_files.dart';
import '../models/topsis_result.dart';
import '../models/tps_alternative.dart';
import '../state/dss_controller.dart';
import '../widgets/scenario_pill_bar.dart';
import '../widgets/storage_info_sheet.dart';
import '../widgets/tps_form_sheet.dart';

class DataScreen extends StatefulWidget {
  const DataScreen({super.key});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  String? _desktopEditingId;
  int _filterTab = 0; // 0 = Prioritas, 1 = Urut Kode, 2 = Bak Penuh (>=60%)
  bool _showSearch = false;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _importCsvFile() async {
    final ctrl = context.read<DssController>();
    try {
      final file = await TpsCsvFiles.pick();
      if (file == null || !mounted) return;
      final imported = TpsCsv.decode(
        file.text,
        startingIndex: ctrl.baseAlternatives.length + 1,
      );
      var replaceAll = false;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text(
              'Impor Data TPS (CSV)',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${file.name} memuat ${imported.length} baris matriks '
                    'keputusan TPS (TPS, Volume, Kepadatan, Jarak, Aksesibilitas).',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: replaceAll,
                    enabled: imported.length >= 2,
                    onChanged: (v) =>
                        setDialogState(() => replaceAll = v ?? false),
                    title: const Text(
                      'Ganti seluruh daftar TPS yang ada',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      imported.length >= 2
                          ? 'Jika tidak dicentang, TPS bernama sama diperbarui & TPS baru ditambahkan.'
                          : 'Butuh minimal 2 baris TPS untuk mengganti semua data.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Impor'),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
      await ctrl.importCsvAlternatives(imported, replaceAll: replaceAll);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${imported.length} TPS berhasil diimpor dari CSV.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is FormatException
                  ? error.message
                  : 'Impor CSV gagal. Coba lagi.',
            ),
          ),
        );
      }
    }
  }

  void _exportCsvDialog(BuildContext context, DssController ctrl) {
    final csvText = ctrl.exportCurrentCsv();
    Clipboard.setData(ClipboardData(text: csvText));

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Ekspor CSV 5 Kolom',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Format 5 kolom (TPS, Volume, Kepadatan, Jarak, Aksesibilitas) disalin ke clipboard:',
                  style:
                      TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SelectableText(
                    csvText,
                    style: AppTheme.mono(size: 12, weight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              try {
                await TpsCsvFiles.save('data_tps_jatinangor.csv', csvText);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (_) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Berkas CSV gagal diunduh. Coba lagi.'),
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.download_outlined),
            label: const Text('Unduh CSV'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  List<TpsAlternative> _filteredAndSorted(
    List<TpsAlternative> raw,
    Map<String, RankedAlternative> rankedMap,
  ) {
    var list = List<TpsAlternative>.from(raw);
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list.where((t) {
        return t.name.toLowerCase().contains(q) ||
            t.description.toLowerCase().contains(q) ||
            t.id.toLowerCase().contains(q);
      }).toList();
    }
    if (_filterTab == 2) {
      final high = list.where((t) => t.c1Volume >= 60).toList();
      if (high.isNotEmpty) list = high;
    }
    if (_filterTab == 0 || _filterTab == 2) {
      list.sort((a, b) {
        final ra = rankedMap[a.id]?.rank ?? 999;
        final rb = rankedMap[b.id]?.rank ?? 999;
        return ra.compareTo(rb);
      });
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final allAlts = ctrl.alternatives;
    final rankedMap = <String, RankedAlternative>{
      for (final r in ctrl.topsisResult.rankedAlternative) r.alternative.id: r,
    };
    final visibleList = _filteredAndSorted(allAlts, rankedMap);

    final avgDist = allAlts.isEmpty
        ? 0.0
        : allAlts.fold<double>(0.0, (s, e) => s + e.c3Distance) /
            allAlts.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 980;
        return Stack(
          children: [
            const Positioned.fill(child: _SoftAmbientWash()),
            if (isWide)
              _buildDesktopLayout(
                context,
                ctrl,
                allAlts,
                visibleList,
                rankedMap,
                avgDist,
              )
            else
              _buildMobileLayout(
                context,
                ctrl,
                allAlts,
                visibleList,
                rankedMap,
                avgDist,
              ),
          ],
        );
      },
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    DssController ctrl,
    List<TpsAlternative> allAlts,
    List<TpsAlternative> visibleList,
    Map<String, RankedAlternative> rankedMap,
    double avgDist,
  ) {
    final scopeLabel = ctrl.includeExtended
        ? 'Semua (${ctrl.totalStoredTpsCount} TPS)'
        : '3 Klaster Jurnal';
    final subStatus = ctrl.isMysqlConnected
        ? '${allAlts.length} klaster · ${ctrl.activeShift?.shortLabel ?? "MySQL"}'
        : '${allAlts.length} klaster · lokal';

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
      children: [
        // 1. Top Header Bar (mengikuti struktur kanan referensi: Title + 2 Circle Buttons)
        Row(
          children: [
            const Expanded(
              child: Text(
                'Data TPS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 23,
                  letterSpacing: -0.6,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            _CircleHeaderBtn(
              icon: _showSearch ? Icons.close_rounded : Icons.search_rounded,
              onTap: () {
                setState(() {
                  _showSearch = !_showSearch;
                  if (!_showSearch) {
                    _searchCtrl.clear();
                    _searchQuery = '';
                  }
                });
              },
            ),
            const SizedBox(width: 8),
            _CircleHeaderBtn(
              icon: Icons.tune_rounded,
              showDot: ctrl.isMysqlConnected,
              onTap: () => showStorageInfoSheet(context),
            ),
          ],
        ),
        if (_showSearch) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            style: const TextStyle(fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Cari nama atau kode TPS...',
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),

        // 2. Context & Quick Actions Filter Chip Row (mengikuti [⚫ Electronics ×] + chips)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              GestureDetector(
                onTap: () => ctrl.toggleExtendedDataset(!ctrl.includeExtended),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.layers_outlined,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        scopeLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.swap_horiz_rounded,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _WhiteChipAction(
                icon: Icons.add_rounded,
                label: 'Tambah',
                accent: AppColors.primaryBlue,
                onTap: () => showTpsFormSheet(context),
              ),
              const SizedBox(width: 7),
              _WhiteChipAction(
                icon: Icons.file_upload_outlined,
                label: 'Impor CSV',
                onTap: _importCsvFile,
              ),
              const SizedBox(width: 7),
              _WhiteChipAction(
                icon: Icons.file_download_outlined,
                label: 'Ekspor',
                onTap: () => _exportCsvDialog(context, ctrl),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 3. Outer Frosted Bento Container dengan 2x2 Summary Grid
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.56),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.surface, width: 1.4),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        subStatus,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => showStorageInfoSheet(context),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.border, width: 0.8),
                        ),
                        child: const Icon(
                          Icons.north_east_rounded,
                          size: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _BentoStatTile(
                        icon: Icons.location_on_outlined,
                        label: 'Total Klaster',
                        value: '${allAlts.length}',
                        caption: 'titik TPS aktif',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BentoStatTile(
                        icon: Icons.delete_outline_rounded,
                        label: 'Rata-rata Isi',
                        value: '${ctrl.averageVolume.round()}%',
                        caption: 'volume bak C1',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _BentoStatTile(
                        icon: Icons.warning_amber_rounded,
                        label: 'Bak Kritis',
                        value: '${ctrl.criticalCount} TPS',
                        caption: 'isi ≥ 80% kapasitas',
                        warmHighlight: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BentoStatTile(
                        icon: Icons.route_outlined,
                        label: 'Rata-rata Rute',
                        value: '${avgDist.toStringAsFixed(1)} km',
                        caption: 'jarak ke TPA (C3)',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 4. Dark-Pill Segmented Filter Bar (mengikuti [⚫ Top Selling | Best Revenue | Low Performing])
        _DarkPillSegmentedBar(
          labels: const ['Prioritas #1', 'Urut Kode', 'Isi Tinggi'],
          selectedIndex: _filterTab,
          onChanged: (i) => setState(() => _filterTab = i),
        ),
        const SizedBox(height: 14),

        // 5. Clean Numbered List Container (mengikuti 01 | Pastel Squircle | Title+Sub | Value+Pill)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.surface, width: 1.4),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            children: [
              for (int i = 0; i < visibleList.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(left: 78, right: 18),
                    child: Divider(height: 1),
                  ),
                _NumberedTpsListItem(
                  indexNumber: i + 1,
                  tps: visibleList[i],
                  ranked: rankedMap[visibleList[i].id],
                  onTap: () =>
                      showTpsFormSheet(context, existing: visibleList[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    DssController ctrl,
    List<TpsAlternative> allAlts,
    List<TpsAlternative> visibleList,
    Map<String, RankedAlternative> rankedMap,
    double avgDist,
  ) {
    final subStatus = ctrl.isMysqlConnected
        ? '${allAlts.length} klaster aktif · MySQL (${ctrl.activeShift?.shortLabel ?? ctrl.mysqlDatabaseName})'
        : '${allAlts.length} klaster aktif · tersimpan di perangkat';

    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Data TPS',
                    style: TextStyle(
                      fontSize: 28,
                      letterSpacing: -0.7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subStatus,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            _WhiteChipAction(
              icon: Icons.layers_outlined,
              label: ctrl.includeExtended
                  ? 'Semua (${ctrl.totalStoredTpsCount})'
                  : '3 Klaster Jurnal',
              accent: AppColors.primaryBlue,
              onTap: () => ctrl.toggleExtendedDataset(!ctrl.includeExtended),
            ),
            const SizedBox(width: 8),
            _WhiteChipAction(
              icon: Icons.file_upload_outlined,
              label: 'Impor CSV',
              onTap: _importCsvFile,
            ),
            const SizedBox(width: 8),
            _WhiteChipAction(
              icon: Icons.file_download_outlined,
              label: 'Ekspor CSV',
              onTap: () => _exportCsvDialog(context, ctrl),
            ),
            const SizedBox(width: 8),
            _CircleHeaderBtn(
              icon: Icons.tune_rounded,
              showDot: ctrl.isMysqlConnected,
              onTap: () => showStorageInfoSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 13,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: AppColors.surface, width: 1.4),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: _BentoStatTile(
                              icon: Icons.location_on_outlined,
                              label: 'Total Klaster',
                              value: '${allAlts.length}',
                              caption: 'titik TPS aktif',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _BentoStatTile(
                              icon: Icons.delete_outline_rounded,
                              label: 'Rata-rata Isi',
                              value: '${ctrl.averageVolume.round()}%',
                              caption: 'volume bak C1',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _BentoStatTile(
                              icon: Icons.warning_amber_rounded,
                              label: 'Bak Kritis',
                              value: '${ctrl.criticalCount} TPS',
                              caption: 'isi ≥ 80%',
                              warmHighlight: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _BentoStatTile(
                              icon: Icons.route_outlined,
                              label: 'Rata-rata Rute',
                              value: '${avgDist.toStringAsFixed(1)} km',
                              caption: 'jarak ke TPA',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _DarkPillSegmentedBar(
                    labels: const ['Prioritas #1', 'Urut Kode', 'Isi Tinggi'],
                    selectedIndex: _filterTab,
                    onChanged: (i) => setState(() => _filterTab = i),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: AppColors.surface, width: 1.4),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < visibleList.length; i++) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.only(left: 78, right: 18),
                              child: Divider(height: 1),
                            ),
                          _NumberedTpsListItem(
                            indexNumber: i + 1,
                            tps: visibleList[i],
                            ranked: rankedMap[visibleList[i].id],
                            selected: _desktopEditingId == visibleList[i].id,
                            onTap: () => setState(
                              () => _desktopEditingId = visibleList[i].id,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 22),
            Expanded(
              flex: 9,
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.border, width: 0.8),
                  boxShadow: AppTheme.softShadow,
                ),
                child: TpsFormPanel(
                  key: ValueKey(_desktopEditingId),
                  existing: allAlts
                      .where((t) => t.id == _desktopEditingId)
                      .firstOrNull,
                  onSaved: () => setState(() => _desktopEditingId = null),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SoftAmbientWash extends StatelessWidget {
  const _SoftAmbientWash();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: 40,
            right: -90,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accentAmber.withValues(alpha: 0.20),
                    AppColors.warningSoft.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 240,
            left: -100,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primaryBlueSoft.withValues(alpha: 0.85),
                    AppColors.primaryBlueSoft.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleHeaderBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  const _CircleHeaderBtn({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.border, width: 0.8),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 19, color: AppColors.textPrimary),
              if (showDot)
                Positioned(
                  top: 9,
                  right: 9,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WhiteChipAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? accent;
  final VoidCallback onTap;

  const _WhiteChipAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final fg = accent ?? AppColors.textPrimary;
    return Material(
      color: AppColors.surface,
      shape: const StadiumBorder(
        side: BorderSide(color: AppColors.border, width: 0.8),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BentoStatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final bool warmHighlight;

  const _BentoStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    this.warmHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        gradient: warmHighlight
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.warningSoft,
                  AppColors.surface.withValues(alpha: 0.96),
                ],
              )
            : null,
        color: warmHighlight ? null : AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: warmHighlight
              ? AppColors.accentAmber.withValues(alpha: 0.28)
              : AppColors.border.withValues(alpha: 0.65),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: warmHighlight
                      ? Colors.white.withValues(alpha: 0.85)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  icon,
                  size: 15,
                  color:
                      warmHighlight ? AppColors.warning : AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                height: 1.05,
                letterSpacing: -0.7,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkPillSegmentedBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _DarkPillSegmentedBar({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9.5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? AppColors.primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: active ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NumberedTpsListItem extends StatelessWidget {
  final int indexNumber;
  final TpsAlternative tps;
  final RankedAlternative? ranked;
  final bool selected;
  final VoidCallback onTap;

  const _NumberedTpsListItem({
    required this.indexNumber,
    required this.tps,
    required this.ranked,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final idxText = indexNumber.toString().padLeft(2, '0');
    final rank = ranked?.rank;
    final score = ranked?.preferenceScore;
    final isFirst = rank == 1;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        color: selected
            ? AppColors.primaryBlueSoft.withValues(alpha: 0.35)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: Text(
                idxText,
                style: AppTheme.mono(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.statusBg(tps.fillStatus),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                tps.id,
                style: AppTheme.mono(
                  size: 13.5,
                  weight: FontWeight.w800,
                  color: AppColors.statusFg(tps.fillStatus),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tps.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Padat ${tps.c2Density.toStringAsFixed(0)}/5 · '
                    '${tps.c3Distance.toStringAsFixed(1)} km · '
                    'Akses ${tps.c4Congestion.toStringAsFixed(0)}/5',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FillStatusBadge(
                  status: tps.fillStatus,
                  customText: '${tps.c1Volume.toStringAsFixed(0)}% isi',
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isFirst
                        ? AppColors.primaryBlueSoft
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    rank != null && score != null
                        ? '#$rank · ${score.toStringAsFixed(2)}'
                        : tps.fillStatusLabel,
                    style: AppTheme.mono(
                      size: 10.5,
                      weight: FontWeight.w700,
                      color:
                          isFirst ? AppColors.primaryBlue : AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
