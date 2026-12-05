import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../core/config/map_config.dart';
import '../core/theme/app_theme.dart';
import '../data/scenarios.dart';
import '../models/topsis_result.dart';
import '../models/tps_alternative.dart';
import '../state/dss_controller.dart';
import '../widgets/jatinangor_map_view.dart';
import '../widgets/scenario_pill_bar.dart';
import '../widgets/tps_detail_sheet.dart';

class PetaScreen extends StatefulWidget {
  const PetaScreen({super.key});

  @override
  State<PetaScreen> createState() => _PetaScreenState();
}

class _PetaScreenState extends State<PetaScreen> {
  final MapController _mapCtrl = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  String? _selectedId;
  bool _showRoute = true;
  bool _cardCollapsed = false;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _selectAndMove(RankedAlternative item) {
    setState(() => _selectedId = item.alternative.id);
    final pt = Scenarios.resolveCoordinates(item.alternative);
    if (pt != null) {
      _mapCtrl.move(pt, 14.9);
    }
  }

  void _stepSelection(List<RankedAlternative> list, int delta) {
    if (list.isEmpty) return;
    final curIdx = list.indexWhere((r) => r.alternative.id == _selectedId);
    final safeIdx = curIdx < 0 ? 0 : curIdx;
    final nextIdx = (safeIdx + delta + list.length) % list.length;
    _selectAndMove(list[nextIdx]);
  }

  void _zoomBy(double delta) {
    final cam = _mapCtrl.camera;
    _mapCtrl.move(
      cam.center,
      (cam.zoom + delta).clamp(Scenarios.mapMinZoom, Scenarios.mapMaxZoom),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final allRanked = ctrl.topsisResult.rankedAlternative;
    final topInset = MediaQuery.paddingOf(context).top;

    final filtered = _query.trim().isEmpty
        ? allRanked
        : allRanked.where((r) {
            final q = _query.toLowerCase();
            return r.alternative.name.toLowerCase().contains(q) ||
                r.alternative.description.toLowerCase().contains(q) ||
                r.alternative.id.toLowerCase().contains(q);
          }).toList();

    final effectiveList = filtered.isNotEmpty ? filtered : allRanked;
    RankedAlternative? activeItem;
    if (_selectedId != null) {
      final i =
          effectiveList.indexWhere((r) => r.alternative.id == _selectedId);
      if (i >= 0) activeItem = effectiveList[i];
    }
    activeItem ??= effectiveList.isNotEmpty ? effectiveList.first : null;

    return Stack(
      children: [
        Positioned.fill(
          child: JatinangorMapView(
            mapController: _mapCtrl,
            rankedItems: effectiveList,
            selectedTpsId: activeItem?.alternative.id,
            showRoute: _showRoute,
            initialZoom: 14.3,
            onTapMarker: _selectAndMove,
          ),
        ),
        Positioned(
          top: topInset + 10,
          left: 16,
          right: 16,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.surface, width: 1.4),
                  boxShadow: AppTheme.softShadow,
                ),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    filled: false,
                    hintText: 'Cari TPS atau kawasan di Jatinangor',
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 7, right: 6),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: AppColors.background,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 46,
                      minHeight: 34,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 16,
          top: topInset + 70,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.surface, width: 1.4),
              boxShadow: AppTheme.softShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Perbesar peta',
                  onPressed: () => _zoomBy(0.7),
                  icon: const Icon(Icons.add_rounded, size: 19),
                ),
                const SizedBox(width: 22, child: Divider(height: 1)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Perkecil peta',
                  onPressed: () => _zoomBy(-0.7),
                  icon: const Icon(Icons.remove_rounded, size: 19),
                ),
                const SizedBox(width: 22, child: Divider(height: 1)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Fokus Jatinangor',
                  onPressed: () =>
                      _mapCtrl.move(Scenarios.jatinangorCenter, 14.2),
                  icon: const Icon(Icons.my_location_rounded, size: 17),
                ),
                const SizedBox(width: 22, child: Divider(height: 1)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Ganti Lapisan Peta (Bersih / Kampus / Satelit)',
                  onPressed: () async {
                    await MapConfig.toggleMapStyle();
                    if (mounted) setState(() {});
                  },
                  icon: ValueListenableBuilder<BaseMapLayerStyle>(
                    valueListenable: MapConfig.mapStyleNotifier,
                    builder: (_, style, __) => Icon(
                      switch (style) {
                        BaseMapLayerStyle.roadmap => Icons.layers_outlined,
                        BaseMapLayerStyle.campusDetail =>
                          Icons.satellite_alt_rounded,
                        BaseMapLayerStyle.satellite => Icons.map_outlined,
                      },
                      size: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (activeItem != null)
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: _BottomMapCard(
                  item: activeItem,
                  showRoute: _showRoute,
                  collapsed: _cardCollapsed,
                  onCollapsedChanged: (v) => setState(() => _cardCollapsed = v),
                  onPrev: () => _stepSelection(effectiveList, -1),
                  onNext: () => _stepSelection(effectiveList, 1),
                  onToggleRoute: () {
                    setState(() => _showRoute = !_showRoute);
                    final pt =
                        Scenarios.resolveCoordinates(activeItem!.alternative);
                    if (pt != null) _mapCtrl.move(pt, 14.5);
                  },
                  onOpenDetail: () =>
                      showTpsDetailSheet(context, activeItem!.alternative.id),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BottomMapCard extends StatelessWidget {
  final RankedAlternative item;
  final bool showRoute;
  final bool collapsed;
  final ValueChanged<bool> onCollapsedChanged;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToggleRoute;
  final VoidCallback onOpenDetail;

  const _BottomMapCard({
    required this.item,
    required this.showRoute,
    required this.collapsed,
    required this.onCollapsedChanged,
    required this.onPrev,
    required this.onNext,
    required this.onToggleRoute,
    required this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final tps = item.alternative;
    final hasCoords = Scenarios.resolveCoordinates(tps) != null;
    final isFirst = item.rank == 1;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v > 120 && !collapsed) onCollapsedChanged(true);
        if (v < -120 && collapsed) onCollapsedChanged(false);
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 15),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.surface, width: 1.4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1C171614),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onCollapsedChanged(!collapsed),
              child: SizedBox(
                width: double.infinity,
                height: 14,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 50,
                  decoration: BoxDecoration(
                    color: isFirst
                        ? AppColors.primaryBlue
                        : AppColors.primaryBlueSoft,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'URUTAN',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: isFirst
                              ? Colors.white.withValues(alpha: 0.8)
                              : AppColors.primaryBlue,
                        ),
                      ),
                      Text(
                        '${item.rank}',
                        style: AppTheme.mono(
                          size: 18.5,
                          weight: FontWeight.w800,
                          color:
                              isFirst ? Colors.white : AppColors.primaryBlue,
                        ),
                      ),
                    ],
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
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13.5,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              tps.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _CircleStepBtn(
                  icon: Icons.chevron_left_rounded,
                  onTap: onPrev,
                ),
                const SizedBox(width: 6),
                _CircleStepBtn(
                  icon: Icons.chevron_right_rounded,
                  onTap: onNext,
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: collapsed
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 11),
                        Row(
                          children: [
                            FillStatusBadge(
                              status: tps.fillStatus,
                              customText:
                                  '${tps.fillStatusLabel} · ${tps.c1Volume.toStringAsFixed(0)}%',
                            ),
                            const SizedBox(width: 8),
                            if (!tps.hasCoordinates)
                              const Expanded(
                                child: Text(
                                  'Titik lokasi perkiraan',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.warning,
                                  ),
                                ),
                              )
                            else
                              const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlueSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'C* ${item.preferenceScore.toStringAsFixed(4)}',
                                style: AppTheme.mono(
                                  size: 11.5,
                                  weight: FontWeight.w800,
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _MapBentoMetricStrip(tps: tps),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: hasCoords ? onToggleRoute : null,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12.5),
                                  decoration: BoxDecoration(
                                    color: showRoute
                                        ? AppColors.primaryBlueSoft
                                        : AppColors.background,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.alt_route_rounded,
                                        size: 16.5,
                                        color: showRoute
                                            ? AppColors.primaryBlue
                                            : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Rute ke TPA',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: showRoute
                                              ? AppColors.primaryBlue
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: onOpenDetail,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12.5),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryBlue,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Lihat detail',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(width: 5),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 16.5,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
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
  }
}

class _MapBentoMetricStrip extends StatelessWidget {
  final TpsAlternative tps;

  const _MapBentoMetricStrip({required this.tps});

  @override
  Widget build(BuildContext context) {
    final statusBg = AppColors.statusBg(tps.fillStatus);
    final statusFg = AppColors.statusFg(tps.fillStatus);

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.65),
          width: 0.8,
        ),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MapMetricTile(
                    icon: Icons.delete_outline_rounded,
                    label: 'Volume Sampah',
                    value: '${tps.c1Volume.toStringAsFixed(0)}%',
                    caption: 'C1 · ${tps.fillStatusLabel}',
                    valueColor: statusFg,
                    highlightColors: [
                      statusBg,
                      AppColors.surface,
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _MapMetricTile(
                    icon: Icons.groups_outlined,
                    label: 'Kepadatan',
                    value: '${tps.c2Density.toStringAsFixed(0)}/5',
                    caption: 'C2 · sekitar TPS',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MapMetricTile(
                    icon: Icons.route_outlined,
                    label: 'Jarak ke TPA',
                    value: '${tps.c3Distance.toStringAsFixed(1)} km',
                    caption: 'C3 · rute jalan',
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _MapMetricTile(
                    icon: Icons.edit_road_rounded,
                    label: 'Akses Jalan',
                    value: '${tps.c4Congestion.toStringAsFixed(0)}/5',
                    caption: 'C4 · hambatan',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MapMetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final Color? valueColor;
  final List<Color>? highlightColors;

  const _MapMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    this.valueColor,
    this.highlightColors,
  });

  @override
  Widget build(BuildContext context) {
    final highlighted = highlightColors != null;
    final accentFg = valueColor ?? AppColors.textPrimary;

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
      decoration: BoxDecoration(
        gradient: highlighted
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: highlightColors!,
              )
            : null,
        color: highlighted ? null : AppColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: highlighted
              ? accentFg.withValues(alpha: 0.16)
              : AppColors.border.withValues(alpha: 0.55),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: highlighted
                      ? Colors.white.withValues(alpha: 0.85)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 13.5,
                  color: highlighted ? accentFg : AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppTheme.mono(
                size: 18,
                weight: FontWeight.w800,
                color: accentFg,
              ),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleStepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleStepBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, size: 19, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
