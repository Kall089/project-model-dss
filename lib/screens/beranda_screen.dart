import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/topsis_result.dart';
import '../state/dss_controller.dart';
import '../widgets/jatinangor_map_view.dart';
import '../widgets/scenario_pill_bar.dart';
import '../widgets/storage_info_sheet.dart';
import '../widgets/tps_detail_sheet.dart';
import '../widgets/tps_form_sheet.dart';

class BerandaScreen extends StatelessWidget {
  const BerandaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final ranked = ctrl.topsisResult.rankedAlternative;
    final top = ranked.isNotEmpty ? ranked.first : null;
    final weights = ctrl.activeValidWeights;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 980;

        return Stack(
          children: [
            Positioned(
              top: -78,
              right: -64,
              child: IgnorePointer(
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: const BoxDecoration(
                    color: AppColors.accentAmber,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            ListView(
              padding: EdgeInsets.fromLTRB(
                isWide ? 28 : 20,
                16,
                isWide ? 28 : 20,
                34,
              ),
              children: [
                if (isWide)
                  _DesktopHeader(
                    onOpenStorage: () => showStorageInfoSheet(context),
                  )
                else ...[
                  _MobileHeader(
                    onOpenStorage: () => showStorageInfoSheet(context),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Prioritas rute\nshift penugasan',
                    style: TextStyle(
                      fontSize: 33,
                      height: 1.1,
                      letterSpacing: -0.9,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Pemeringkatan klaster kunjungan TPS setiap awal shift berbasis AHP–TOPSIS.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 11,
                        child: _LeftDashboardColumn(
                          ctrl: ctrl,
                          ranked: ranked,
                          top: top,
                          weights: weights,
                          showMiniMapCard: false,
                        ),
                      ),
                      const SizedBox(width: 22),
                      Expanded(
                        flex: 13,
                        child: _DesktopMapSideCard(
                          ranked: ranked,
                          top: top,
                          onOpenMapTab: () => ctrl.setTab(1),
                          onOpenDetail: (id) => showTpsDetailSheet(context, id),
                        ),
                      ),
                    ],
                  )
                else
                  _LeftDashboardColumn(
                    ctrl: ctrl,
                    ranked: ranked,
                    top: top,
                    weights: weights,
                    showMiniMapCard: true,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MobileHeader extends StatelessWidget {
  final VoidCallback onOpenStorage;
  const _MobileHeader({required this.onOpenStorage});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryBlue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: Colors.white,
            size: 21,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sampah Jatinangor',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                ctrl.isMysqlConnected && ctrl.activeShift != null
                    ? 'MySQL · ${ctrl.activeShift!.shortLabel}'
                    : 'Kec. Jatinangor, Sumedang',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: AppColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.border, width: 0.8),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onOpenStorage,
            child: const Padding(
              padding: EdgeInsets.all(10),
              child: Icon(
                Icons.layers_outlined,
                size: 19,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DesktopHeader extends StatelessWidget {
  final VoidCallback onOpenStorage;

  const _DesktopHeader({
    required this.onOpenStorage,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Prioritas rute shift penugasan',
                style: TextStyle(
                  fontSize: 30,
                  letterSpacing: -0.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Pemeringkatan klaster kunjungan TPS setiap awal shift berbasis AHP–TOPSIS.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _SoftPillButton(
          label: 'Sumber data',
          icon: Icons.layers_outlined,
          bg: AppColors.surface,
          fg: AppColors.textPrimary,
          hasBorder: true,
          onTap: onOpenStorage,
        ),
      ],
    );
  }
}

class _LeftDashboardColumn extends StatelessWidget {
  final DssController ctrl;
  final List<RankedAlternative> ranked;
  final RankedAlternative? top;
  final List<double> weights;
  final bool showMiniMapCard;

  const _LeftDashboardColumn({
    required this.ctrl,
    required this.ranked,
    required this.top,
    required this.weights,
    required this.showMiniMapCard,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (top != null)
          _HeroTopCard(
            item: top!,
            onTap: () => showTpsDetailSheet(context, top!.alternative.id),
          ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SummaryMetricCard(
                  icon: Icons.speed_rounded,
                  iconBg: AppColors.successSoft,
                  iconFg: AppColors.success,
                  value: '${ctrl.averageVolume.round()}%',
                  label: 'Isi rata-rata\nbak',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryMetricCard(
                  icon: Icons.warning_amber_rounded,
                  iconBg: AppColors.dangerSoft,
                  iconFg: AppColors.danger,
                  value: '${ctrl.criticalCount}/${ctrl.alternatives.length}',
                  label: 'TPS isi ≥ 80%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryMetricCard(
                  icon: Icons.balance_rounded,
                  iconBg: AppColors.purpleSoft,
                  iconFg: AppColors.purple,
                  value: ctrl.ahpResult.cr.toStringAsFixed(4),
                  label: ctrl.ahpResult.isValid
                      ? 'Konsistensi\nbobot'
                      : 'CR > 0.10\n(ditahan)',
                ),
              ),
            ],
          ),
        ),
        if (showMiniMapCard) ...[
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => ctrl.setTab(1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(18, 16, 14, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sebaran TPS',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              SizedBox(height: 1),
                              Text(
                                'Kec. Jatinangor, Sumedang',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'Buka peta',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: AppColors.primaryBlue,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 118,
                    child: IgnorePointer(
                      child: JatinangorMapView(
                        rankedItems: ranked,
                        showRoute: true,
                        interactive: false,
                        initialZoom: 13.7,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: Text(
                'Urutan angkut',
                style: TextStyle(
                  fontSize: 21,
                  height: 1.15,
                  letterSpacing: -0.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            _SoftPillButton(
              label: 'Tambah TPS',
              icon: Icons.add_rounded,
              bg: AppColors.primaryBlueSoft,
              fg: AppColors.primaryBlue,
              onTap: () => showTpsFormSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final item in ranked) ...[
          _TpsRankItemCard(
            item: item,
            onTap: () => showTpsDetailSheet(context, item.alternative.id),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bobot kriteria',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Hasil AHP · CR ${ctrl.ahpResult.cr.toStringAsFixed(4)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _SoftPillButton(
                      label: 'Atur bobot',
                      bg: AppColors.primaryBlueSoft,
                      fg: AppColors.primaryBlue,
                      onTap: () => ctrl.setTab(3, analysisTab: 0),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 10,
                  child: Row(
                    children: List.generate(4, (j) {
                      final flexVal =
                          ((weights[j] * 1000).round()).clamp(1, 1000);
                      return Expanded(
                        flex: flexVal,
                        child: Container(
                          margin: EdgeInsets.only(right: j < 3 ? 4 : 0),
                          decoration: BoxDecoration(
                            color: AppColors.criteriaColors[j],
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                _WeightLegendItem(
                  color: AppColors.criteriaColors[0],
                  title: 'Volume aktual sampah',
                  sub: 'C1',
                  pct: weights[0],
                ),
                const Divider(height: 20),
                _WeightLegendItem(
                  color: AppColors.criteriaColors[1],
                  title: 'Kepadatan penduduk sekitar TPS',
                  sub: 'C2',
                  pct: weights[1],
                ),
                const Divider(height: 20),
                _WeightLegendItem(
                  color: AppColors.criteriaColors[2],
                  title: 'Jarak tempuh ke TPA',
                  sub: 'C3',
                  pct: weights[2],
                ),
                const Divider(height: 20),
                _WeightLegendItem(
                  color: AppColors.criteriaColors[3],
                  title: 'Tingkat aksesibilitas jalan',
                  sub: 'C4',
                  pct: weights[3],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class _DesktopMapSideCard extends StatelessWidget {
  final List<RankedAlternative> ranked;
  final RankedAlternative? top;
  final VoidCallback onOpenMapTab;
  final ValueChanged<String> onOpenDetail;

  const _DesktopMapSideCard({
    required this.ranked,
    required this.top,
    required this.onOpenMapTab,
    required this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 18, 14),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Peta TPS',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Kec. Jatinangor, Sumedang · rute jalan raya menuju TPA',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                _SoftPillButton(
                  label: 'Buka penuh',
                  icon: Icons.alt_route_rounded,
                  bg: AppColors.primaryBlueSoft,
                  fg: AppColors.primaryBlue,
                  onTap: onOpenMapTab,
                ),
              ],
            ),
          ),
          SizedBox(
            height: 470,
            child: JatinangorMapView(
              rankedItems: ranked,
              selectedTpsId: top?.alternative.id,
              initialZoom: 14.2,
              onTapMarker: (item) => onOpenDetail(item.alternative.id),
            ),
          ),
          if (top != null)
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '1 · ${top!.alternative.name}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${top!.alternative.description} · ${top!.alternative.c3Distance.toStringAsFixed(1)} km ke TPA',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _SoftPillButton(
                    label: 'Detail',
                    icon: Icons.arrow_forward_rounded,
                    bg: AppColors.primaryBlue,
                    fg: Colors.white,
                    onTap: () => onOpenDetail(top!.alternative.id),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroTopCard extends StatelessWidget {
  final RankedAlternative item;
  final VoidCallback onTap;

  const _HeroTopCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tps = item.alternative;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Material(
        color: AppColors.primaryBlue,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -34,
                bottom: -18,
                child: IgnorePointer(
                  child: Container(
                    width: 138,
                    height: 138,
                    decoration: const BoxDecoration(
                      color: AppColors.accentAmber,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 21,
                                  height: 21,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryBlue,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '1',
                                    style: AppTheme.mono(
                                      size: 11.5,
                                      weight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                const Flexible(
                                  child: Text(
                                    'Angkut pertama',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.primaryBlue,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'Skor ${item.preferenceScore.toStringAsFixed(4)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.mono(
                                size: 13.5,
                                weight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.94),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TPS Area',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                tps.shortName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  height: 1.08,
                                  letterSpacing: -0.8,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 14,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      tps.description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.88),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _HeroPill(
                                    '${tps.c1Volume.toStringAsFixed(0)}% terisi',
                                  ),
                                  _HeroPill(
                                    '${tps.c3Distance.toStringAsFixed(1)} km ke TPA',
                                  ),
                                  _HeroPill(
                                    'aksesibilitas ${tps.c4Congestion.toStringAsFixed(0)}/5',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _VectorBinIllustration(volumePct: tps.c1Volume),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final String text;
  const _HeroPill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.17),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _VectorBinIllustration extends StatelessWidget {
  final double volumePct;
  const _VectorBinIllustration({required this.volumePct});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: (volumePct / 100.0).clamp(0.08, 1.0)),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, fillRatio, _) {
        final fillColor = volumePct >= 80
            ? const Color(0xFFC93026)
            : (volumePct >= 60
                ? const Color(0xFFD97706)
                : const Color(0xFF15803D));
        return CustomPaint(
          size: const Size(74, 86),
          painter: _BinVectorPainter(
            fillRatio: fillRatio,
            fillColor: fillColor,
          ),
        );
      },
    );
  }
}

class _BinVectorPainter extends CustomPainter {
  final double fillRatio;
  final Color fillColor;

  const _BinVectorPainter({
    required this.fillRatio,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyRect = RRect.fromLTRBR(
      8,
      14,
      w - 8,
      h - 3,
      const Radius.circular(9),
    );

    final glassPaint = Paint()
      ..color = const Color(0xFFFDFBF7)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(bodyRect, glassPaint);

    canvas.save();
    final innerClip = RRect.fromLTRBR(
      10.5,
      16.5,
      w - 10.5,
      h - 5.5,
      const Radius.circular(6.5),
    );
    canvas.clipRRect(innerClip);

    final innerHeight = (h - 5.5) - 16.5;
    final fillTop = (h - 5.5) - (innerHeight * fillRatio);
    canvas.drawRect(
      Rect.fromLTRB(10, fillTop, w - 10, h - 5),
      Paint()..color = fillColor,
    );

    canvas.drawRect(
      Rect.fromLTRB(13, 18, 18, h - 7),
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.restore();

    final strokePaint = Paint()
      ..color = const Color(0xFF231F1D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawRRect(bodyRect, strokePaint);

    final lidRect = RRect.fromLTRBR(
      3,
      7,
      w - 3,
      13.5,
      const Radius.circular(4),
    );
    canvas.drawRRect(lidRect, Paint()..color = const Color(0xFF231F1D));
  }

  @override
  bool shouldRepaint(covariant _BinVectorPainter oldDelegate) {
    return oldDelegate.fillRatio != fillRatio ||
        oldDelegate.fillColor != fillColor;
  }
}

class _SummaryMetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String value;
  final String label;

  const _SummaryMetricCard({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: iconFg),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              maxLines: 1,
              style: AppTheme.mono(
                size: 20,
                weight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                height: 1.28,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TpsRankItemCard extends StatelessWidget {
  final RankedAlternative item;
  final VoidCallback onTap;

  const _TpsRankItemCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tps = item.alternative;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.statusBg(tps.fillStatus),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${item.rank}',
                  style: AppTheme.mono(
                    size: 18,
                    weight: FontWeight.w800,
                    color: AppColors.statusFg(tps.fillStatus),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            tps.shortName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FillStatusBadge(status: tps.fillStatus),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${tps.c1Volume.toStringAsFixed(0)}% volume · ${tps.c3Distance.toStringAsFixed(1)} km · akses ${tps.c4Congestion.toStringAsFixed(0)}/5',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: item.preferenceScore.clamp(0.0, 1.0),
                        minHeight: 4.5,
                        backgroundColor: AppColors.surfaceSoft,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.preferenceScore.toStringAsFixed(4),
                    style: AppTheme.mono(size: 15.5, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 1),
                  const Text(
                    'skor',
                    style:
                        TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoftPillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color bg;
  final Color fg;
  final bool hasBorder;
  final VoidCallback onTap;

  const _SoftPillButton({
    required this.label,
    this.icon,
    required this.bg,
    required this.fg,
    this.hasBorder = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      shape: StadiumBorder(
        side: hasBorder
            ? const BorderSide(color: AppColors.border, width: 0.8)
            : BorderSide.none,
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9.5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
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

class _WeightLegendItem extends StatelessWidget {
  final Color color;
  final String title;
  final String sub;
  final double pct;

  const _WeightLegendItem({
    required this.color,
    required this.title,
    required this.sub,
    required this.pct,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                sub,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '${(pct * 100).toStringAsFixed(1)}%',
          style: AppTheme.mono(size: 14.5, weight: FontWeight.w800),
        ),
      ],
    );
  }
}
