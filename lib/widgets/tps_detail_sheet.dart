import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../data/scenarios.dart';
import '../state/dss_controller.dart';
import 'jatinangor_map_view.dart';
import 'scenario_pill_bar.dart';
import 'tps_form_sheet.dart';

void showTpsDetailSheet(BuildContext context, String tpsId) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => TpsDetailSheet(tpsId: tpsId),
  );
}

class TpsDetailSheet extends StatelessWidget {
  final String tpsId;

  const TpsDetailSheet({super.key, required this.tpsId});

  double _relativeUrgencyPosition(
    int criterionIdx,
    double val,
    List<double> allColVals,
    bool isBenefit,
  ) {
    if (allColVals.isEmpty) return 0.5;
    double minV = allColVals.first;
    double maxV = allColVals.first;
    for (final x in allColVals) {
      if (x < minV) minV = x;
      if (x > maxV) maxV = x;
    }
    if ((maxV - minV).abs() < 1e-9) return 0.5;
    final norm = (val - minV) / (maxV - minV);
    return (isBenefit ? norm : (1.0 - norm)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final rankedList = ctrl.topsisResult.rankedAlternative;
    final idx = rankedList.indexWhere((r) => r.alternative.id == tpsId);
    if (idx < 0) return const SizedBox.shrink();

    final item = rankedList[idx];
    final tps = item.alternative;
    final coords = Scenarios.resolveCoordinates(tps);
    final weights = ctrl.activeValidWeights;
    final allTps = ctrl.alternatives;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      builder: (context, scrollCtrl) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: Container(
            color: AppColors.background,
            child: ListView(
              controller: scrollCtrl,
              padding: EdgeInsets.zero,
              children: [
                SizedBox(
                  height: 210,
                  child: Stack(
                    children: [
                      JatinangorMapView(
                        rankedItems: rankedList,
                        selectedTpsId: tps.id,
                        interactive: false,
                        initialZoom: 15.2,
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.border, width: 0.8),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: const Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            ctrl.setTab(1);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: AppColors.border, width: 0.8),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.map_outlined,
                                  size: 16,
                                  color: AppColors.textPrimary,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Buka peta',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TPS Area · ${tps.id}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tps.shortName,
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color:
                                  AppColors.accentAmber.withValues(alpha: 0.25),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'URUTAN',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${item.rank}/${rankedList.length}',
                                  style: AppTheme.mono(
                                    size: 19,
                                    weight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _DetailPill(
                            text: 'Klaster ${tps.id}',
                            bg: AppColors.surface,
                            fg: AppColors.textPrimary,
                          ),
                          FillStatusBadge(
                            status: tps.fillStatus,
                            customText:
                                '${tps.fillStatusLabel} · ${tps.c1Volume.toStringAsFixed(0)}%',
                          ),
                          _DetailPill(
                            text:
                                'Skor ${item.preferenceScore.toStringAsFixed(4)}',
                            bg: AppColors.primaryBlueSoft,
                            fg: AppColors.primaryBlue,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlueSoft,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.location_on_outlined,
                                  color: AppColors.primaryBlue,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tps.description.isEmpty
                                          ? tps.name
                                          : tps.description,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      coords != null
                                          ? '${coords.latitude.toStringAsFixed(4)}, ${coords.longitude.toStringAsFixed(4)} · jaringan jalan raya aktif'
                                          : 'Belum memiliki titik koordinat peta',
                                      style: AppTheme.mono(
                                        size: 11.5,
                                        weight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Data kriteria',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _DetailCriterionBar(
                                icon: Icons.delete_outline,
                                title: 'Volume aktual sampah',
                                tag: 'benefit',
                                isBenefit: true,
                                valueText:
                                    '${tps.c1Volume.toStringAsFixed(0)}%',
                                progress:
                                    (tps.c1Volume / 100.0).clamp(0.0, 1.0),
                                color: AppColors.danger,
                                iconBg: AppColors.primaryBlueSoft,
                                iconFg: AppColors.primaryBlue,
                              ),
                              const Divider(height: 22),
                              _DetailCriterionBar(
                                icon: Icons.groups_outlined,
                                title: 'Kepadatan penduduk sekitar TPS',
                                tag: 'benefit',
                                isBenefit: true,
                                valueText:
                                    '${tps.c2Density.toStringAsFixed(0)} / 5',
                                progress: (tps.c2Density / 5.0).clamp(0.0, 1.0),
                                color: AppColors.primaryBlue
                                    .withValues(alpha: 0.45),
                                iconBg: AppColors.purpleSoft,
                                iconFg: AppColors.purple,
                              ),
                              const Divider(height: 22),
                              _DetailCriterionBar(
                                icon: Icons.terrain_outlined,
                                title: 'Jarak tempuh ke TPA',
                                tag: 'cost',
                                isBenefit: false,
                                valueText:
                                    '${tps.c3Distance.toStringAsFixed(1)} km',
                                progress:
                                    (tps.c3Distance / 15.0).clamp(0.0, 1.0),
                                color: AppColors.accentAmber,
                                iconBg: AppColors.warningSoft,
                                iconFg: AppColors.warning,
                              ),
                              const Divider(height: 22),
                              _DetailCriterionBar(
                                icon: Icons.edit_road_rounded,
                                title: 'Tingkat aksesibilitas jalan',
                                tag: 'cost',
                                isBenefit: false,
                                valueText:
                                    '${tps.c4Congestion.toStringAsFixed(0)} / 5',
                                progress:
                                    (tps.c4Congestion / 5.0).clamp(0.0, 1.0),
                                color: AppColors.accentAmber,
                                iconBg: AppColors.dangerSoft,
                                iconFg: AppColors.danger,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Alasan urutan ke–${item.rank}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Posisi TPS ini dibanding ${allTps.length} TPS lain. Makin ke kanan, makin perlu didahulukan.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              for (int j = 0; j < 4; j++) ...[
                                _RelativePositionTrack(
                                  title: ctrl.criteria[j].name,
                                  weightPct: weights[j] * 100,
                                  position: _relativeUrgencyPosition(
                                    j,
                                    tps.values[j],
                                    allTps.map((e) => e.values[j]).toList(),
                                    ctrl.criteria[j].isBenefit,
                                  ),
                                ),
                                if (j < 3) const SizedBox(height: 14),
                              ],
                              const Divider(height: 24),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _DistanceStat(
                                    label: 'D+ ke ideal',
                                    value: item.distancePositive
                                        .toStringAsFixed(4),
                                    color: AppColors.textPrimary,
                                  ),
                                  _DistanceStat(
                                    label: 'D- ke terburuk',
                                    value: item.distanceNegative
                                        .toStringAsFixed(4),
                                    color: AppColors.textPrimary,
                                  ),
                                  _DistanceStat(
                                    label: 'C* = D-/(D++D-)',
                                    value:
                                        item.preferenceScore.toStringAsFixed(4),
                                    color: AppColors.primaryBlue,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryBlue,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                                showTpsFormSheet(context, existing: tps);
                              },
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text(
                                'Ubah data TPS',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () {
                              Navigator.pop(context);
                              ctrl.setTab(3, analysisTab: 1);
                            },
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Icon(
                                Icons.bar_chart_rounded,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DetailPill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _DetailPill({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _DetailCriterionBar extends StatelessWidget {
  final IconData icon;
  final String title;
  final String tag;
  final bool isBenefit;
  final String valueText;
  final double progress;
  final Color color;
  final Color iconBg;
  final Color iconFg;

  const _DetailCriterionBar({
    required this.icon,
    required this.title,
    required this.tag,
    required this.isBenefit,
    required this.valueText,
    required this.progress,
    required this.color,
    required this.iconBg,
    required this.iconFg,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 20, color: iconFg),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    tag,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isBenefit ? AppColors.success : AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceSoft,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(valueText, style: AppTheme.mono(size: 15)),
      ],
    );
  }
}

class _RelativePositionTrack extends StatelessWidget {
  final String title;
  final double weightPct;
  final double position;

  const _RelativePositionTrack({
    required this.title,
    required this.weightPct,
    required this.position,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            Text(
              'bobot ${weightPct.toStringAsFixed(1)}%',
              style: AppTheme.mono(
                size: 12,
                weight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final dotX = (position * (maxW - 16)).clamp(0.0, maxW - 16);
            return SizedBox(
              height: 16,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 4,
                    width: maxW,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Container(
                    height: 4,
                    width: dotX + 8,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Positioned(
                    left: dotX,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DistanceStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _DistanceStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
        ),
        const SizedBox(height: 3),
        Text(value, style: AppTheme.mono(size: 16, color: color)),
      ],
    );
  }
}
