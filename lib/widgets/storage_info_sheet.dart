import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../data/mysql_api_service.dart';
import '../state/dss_controller.dart';

void showStorageInfoSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const StorageInfoSheet(),
  );
}

class StorageInfoSheet extends StatefulWidget {
  const StorageInfoSheet({super.key});

  @override
  State<StorageInfoSheet> createState() => _StorageInfoSheetState();
}

class _StorageInfoSheetState extends State<StorageInfoSheet> {
  bool _reconnecting = false;
  int? _loadingShiftId;

  Future<void> _handleReconnect(DssController ctrl) async {
    setState(() => _reconnecting = true);
    final ok = await ctrl.reconnectMysql();
    if (!mounted) return;
    setState(() => _reconnecting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Terhubung ke MySQL (${ctrl.mysqlDatabaseName}).'
              : 'Server API belum aktif di ${ctrl.apiBaseUrl}. Memakai data lokal.',
        ),
      ),
    );
  }

  Future<void> _handleSelectShift(DssController ctrl, ShiftInfo s) async {
    setState(() => _loadingShiftId = s.id);
    try {
      await ctrl.selectShift(s.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat shift dari MySQL.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingShiftId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final connected = ctrl.isMysqlConnected;
    final counts = ctrl.mysqlCounts;
    final shifts = ctrl.shifts;
    final activeShift = ctrl.activeShift;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: connected ? 0.78 : 0.56,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (context, scrollCtrl) {
        return SingleChildScrollView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Sumber Data & MySQL',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: connected
                                  ? AppColors.success
                                  : AppColors.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              connected
                                  ? 'Terhubung · MySQL (${ctrl.mysqlDatabaseName})'
                                  : 'Mode Lokal · Server MySQL belum aktif',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: _reconnecting
                                ? null
                                : () => _handleReconnect(ctrl),
                            icon: _reconnecting
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded, size: 16),
                            label: const Text('Sinkron'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        connected
                            ? '${counts['tps'] ?? ctrl.totalStoredTpsCount} TPS · '
                              '${counts['shift_penugasan'] ?? shifts.length} shift · '
                              '${counts['observasi_tps'] ?? 0} observasi · '
                              '${counts['sesi_perhitungan'] ?? 0} sesi ranking'
                            : 'Jalankan "cd server && npm start" untuk terhubung ke MySQL (${ctrl.apiBaseUrl}).',
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (connected) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _showMysqlTableExplorer(context),
                              icon: const Icon(
                                Icons.table_chart_outlined,
                                size: 17,
                              ),
                              label: const Text('Lihat Tabel MySQL'),
                            ),
                            TextButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: ctrl.apiBaseUrl),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'URL Web Explorer disalin: ${ctrl.apiBaseUrl}',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 15),
                              label: Text(ctrl.apiBaseUrl),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Cakupan Alternatif TPS',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _ScopeOptionButton(
                        title: '3 Klaster Jurnal',
                        subtitle: 'Ciseke, Hegarmanah, Sayang',
                        selected: !ctrl.includeExtended,
                        onTap: () => ctrl.toggleExtendedDataset(false),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _ScopeOptionButton(
                        title: 'Semua TPS (${ctrl.totalStoredTpsCount})',
                        subtitle: 'Seluruh titik Jatinangor',
                        selected: ctrl.includeExtended,
                        onTap: () => ctrl.toggleExtendedDataset(true),
                      ),
                    ),
                  ],
                ),
              ),
              if (connected && shifts.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Riwayat Input Shift Penugasan (MySQL)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih shift untuk memuat matriks keputusan X dari tabel observasi_tps:',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: shifts.map((s) {
                    final isSelected = activeShift?.id == s.id;
                    final isLoading = _loadingShiftId == s.id;
                    return ChoiceChip(
                      label: Text(
                        isLoading ? '${s.shortLabel}...' : s.shortLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primaryBlue,
                      backgroundColor: AppColors.surface,
                      showCheckmark: false,
                      onSelected: (_) => _handleSelectShift(ctrl, s),
                    );
                  }).toList(),
                ),
                if (activeShift != null && activeShift.catatan.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Petugas ${activeShift.petugas}: ${activeShift.catatan}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () {
                        ctrl.randomizeCurrentScenario();
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.shuffle_rounded, size: 17),
                      label: const Text('Acak Simulasi'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () async {
                        ctrl.resetAhpToPreset();
                        await ctrl.resetCurrentScenario();
                        if (context.mounted) Navigator.pop(context);
                      },
                      icon: const Icon(Icons.restart_alt_rounded, size: 17),
                      label: const Text('Reset ke Jurnal'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMysqlTableExplorer(BuildContext parentContext) {
    showModalBottomSheet<void>(
      context: parentContext,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _MysqlTableExplorerSheet(),
    );
  }
}

class _ScopeOptionButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ScopeOptionButton({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: selected
                    ? Colors.white.withValues(alpha: 0.85)
                    : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MysqlTableExplorerSheet extends StatefulWidget {
  const _MysqlTableExplorerSheet();

  @override
  State<_MysqlTableExplorerSheet> createState() =>
      _MysqlTableExplorerSheetState();
}

class _MysqlTableExplorerSheetState extends State<_MysqlTableExplorerSheet> {
  static const List<(String, String)> _tables = [
    ('v_matriks_keputusan_terkini', 'Matriks X'),
    ('v_ranking_terakhir', 'Ranking C*'),
    ('tps', 'Master TPS'),
    ('shift_penugasan', 'Shift'),
    ('observasi_tps', 'Observasi'),
    ('hasil_ranking', 'Riwayat Skor'),
  ];

  String _selected = _tables.first.$1;
  Future<MysqlTableData>? _future;

  @override
  void initState() {
    super.initState();
    _load(_selected);
  }

  void _load(String table) {
    final ctrl = context.read<DssController>();
    setState(() {
      _selected = table;
      _future = ctrl.fetchMysqlTable(table);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      builder: (context, scrollCtrl) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Isi Tabel MySQL',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _tables.map((entry) {
                    final active = entry.$1 == _selected;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: active,
                        showCheckmark: false,
                        selectedColor: AppColors.darkPill,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : AppColors.textPrimary,
                        ),
                        onSelected: (_) => _load(entry.$1),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'SELECT * FROM $_selected;',
                style: AppTheme.mono(
                  size: 11.5,
                  color: AppColors.primaryBlue,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: FutureBuilder<MysqlTableData>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return Center(
                        child: Text(
                          'Gagal membaca tabel MySQL: ${snap.error}',
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      );
                    }
                    final rows = snap.data?.rows ?? const [];
                    if (rows.isEmpty) {
                      return const Center(child: Text('Tabel kosong.'));
                    }
                    final cols = rows.first.keys.toList();
                    return SingleChildScrollView(
                      controller: scrollCtrl,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowHeight: 38,
                          dataRowMinHeight: 36,
                          dataRowMaxHeight: 44,
                          columnSpacing: 18,
                          columns: [
                            for (final c in cols)
                              DataColumn(
                                label: Text(
                                  c,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                          rows: [
                            for (final r in rows)
                              DataRow(
                                cells: [
                                  for (final c in cols)
                                    DataCell(
                                      Text(
                                        '${r[c] ?? "-"}',
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
