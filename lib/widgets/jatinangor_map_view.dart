import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../core/config/map_config.dart';
import '../core/theme/app_theme.dart';
import '../data/road_routing_service.dart';
import '../data/scenarios.dart';
import '../models/topsis_result.dart';
import '../models/tps_alternative.dart';

class JatinangorMapView extends StatefulWidget {
  final List<RankedAlternative> rankedItems;
  final String? selectedTpsId;
  final bool showRoute;
  final bool interactive;
  final double initialZoom;
  final LatLng? focusCenter;
  final MapController? mapController;
  final ValueChanged<RankedAlternative>? onTapMarker;

  const JatinangorMapView({
    super.key,
    required this.rankedItems,
    this.selectedTpsId,
    this.showRoute = true,
    this.interactive = true,
    this.initialZoom = 14.3,
    this.focusCenter,
    this.mapController,
    this.onTapMarker,
  });

  @override
  State<JatinangorMapView> createState() => _JatinangorMapViewState();
}

class _JatinangorMapViewState extends State<JatinangorMapView> {
  List<LatLng> _dynamicRoute = const [];
  String? _loadedForKey;

  RankedAlternative? _resolveActive() {
    if (widget.selectedTpsId != null) {
      final idx = widget.rankedItems
          .indexWhere((r) => r.alternative.id == widget.selectedTpsId);
      if (idx >= 0) return widget.rankedItems[idx];
    }
    return widget.rankedItems.isNotEmpty ? widget.rankedItems.first : null;
  }

  @override
  void initState() {
    super.initState();
    MapConfig.apiKeyNotifier.addListener(_onMapConfigChanged);
    MapConfig.googleTileSessionNotifier.addListener(_onMapConfigChanged);
    MapConfig.mapStyleNotifier.addListener(_onMapConfigChanged);
    _ensureRouteLoaded();
  }

  @override
  void dispose() {
    MapConfig.apiKeyNotifier.removeListener(_onMapConfigChanged);
    MapConfig.googleTileSessionNotifier.removeListener(_onMapConfigChanged);
    MapConfig.mapStyleNotifier.removeListener(_onMapConfigChanged);
    super.dispose();
  }

  void _onMapConfigChanged() {
    _loadedForKey = null;
    _dynamicRoute = const [];
    _ensureRouteLoaded();
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant JatinangorMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureRouteLoaded();
  }

  void _ensureRouteLoaded() {
    if (!widget.showRoute) return;
    final active = _resolveActive();
    if (active == null) return;

    final tps = active.alternative;
    final pt = Scenarios.resolveCoordinates(tps);
    if (pt == null) {
      if (_dynamicRoute.isNotEmpty) setState(() => _dynamicRoute = const []);
      return;
    }

    final reqKey =
        '${MapConfig.activeApiKey}:${tps.id}:${pt.latitude.toStringAsFixed(5)},${pt.longitude.toStringAsFixed(5)}';
    if (_loadedForKey == reqKey && _dynamicRoute.isNotEmpty) return;

    final instant = RoadRoutingService.getInstantRoute(tps);
    if (instant != null) {
      _loadedForKey = reqKey;
      _dynamicRoute = instant;
      return;
    }

    _loadedForKey = reqKey;
    RoadRoutingService.fetchDrivingRoute(tps).then((fetched) {
      if (!mounted || _loadedForKey != reqKey) return;
      setState(() => _dynamicRoute = fetched);
    });
  }

  Color _pinColor(FillStatus status) {
    switch (status) {
      case FillStatus.kritis:
        return AppColors.danger;
      case FillStatus.tinggi:
        return AppColors.accentAmber;
      case FillStatus.normal:
        return AppColors.primaryBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeItem = _resolveActive();
    final activePt = activeItem != null
        ? Scenarios.resolveCoordinates(activeItem.alternative)
        : null;

    final routePoints = (widget.showRoute && activeItem != null)
        ? (RoadRoutingService.getInstantRoute(activeItem.alternative) ??
            _dynamicRoute)
        : const <LatLng>[];

    final center = widget.focusCenter ?? activePt ?? Scenarios.jatinangorCenter;

    final markers = <Marker>[];

    if (widget.showRoute && routePoints.length >= 2) {
      final destPt = routePoints.last;
      markers.add(
        Marker(
          point: destPt,
          width: 18,
          height: 18,
          alignment: Alignment.center,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.primaryBlue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlue.withValues(alpha: 0.35),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      );
      markers.add(
        Marker(
          point: destPt,
          width: 164,
          height: 34,
          alignment: Alignment.bottomRight,
          child: Transform.translate(
            offset: const Offset(-8, -10),
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.darkPill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.north_east_rounded,
                      color: AppColors.accentAmber,
                      size: 13,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'TPA · arah Sumedang',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    for (final item in widget.rankedItems.reversed) {
      final pt = Scenarios.resolveCoordinates(item.alternative);
      if (pt == null) continue;
      final isSelected = activeItem?.alternative.id == item.alternative.id;
      final color = _pinColor(item.alternative.fillStatus);
      final w = isSelected ? 46.0 : 36.0;
      final h = isSelected ? 56.0 : 44.0;

      markers.add(
        Marker(
          point: pt,
          width: w,
          height: h,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: widget.onTapMarker != null
                ? () => widget.onTapMarker!(item)
                : null,
            child: _SeamlessTeardropPin(
              rank: item.rank,
              color: color,
              isSelected: isSelected,
              width: w,
              height: h,
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        ColoredBox(
          color: const Color(0xFFF2EFE9),
          child: FlutterMap(
            mapController: widget.mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: widget.initialZoom,
              minZoom: Scenarios.mapMinZoom,
              maxZoom: Scenarios.mapMaxZoom,
              cameraConstraint: CameraConstraint.contain(
                bounds: LatLngBounds(
                  Scenarios.boundsSouthWest,
                  Scenarios.boundsNorthEast,
                ),
              ),
              interactionOptions: InteractionOptions(
                flags: widget.interactive
                    ? InteractiveFlag.all
                    : InteractiveFlag.none,
              ),
            ),
            children: [
              TileLayer(
                key: ValueKey(
                  '${MapConfig.googleTileSessionNotifier.value ?? "free"}_${MapConfig.mapStyleNotifier.value.name}',
                ),
                urlTemplate: MapConfig.googleTileSessionNotifier.value != null
                    ? 'https://tile.googleapis.com/v1/2dtiles/{z}/{x}/{y}?session=${MapConfig.googleTileSessionNotifier.value}&key=${MapConfig.activeApiKey}'
                    : switch (MapConfig.mapStyleNotifier.value) {
                        BaseMapLayerStyle.roadmap =>
                          'https://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}',
                        BaseMapLayerStyle.campusDetail =>
                          'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                        BaseMapLayerStyle.satellite =>
                          'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                      },
                userAgentPackageName: 'id.jatinangor.dss.sampah',
              ),
              if (activePt != null && activeItem != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: activePt,
                      radius: 24,
                      color: _pinColor(activeItem.alternative.fillStatus)
                          .withValues(alpha: 0.14),
                      borderColor: _pinColor(activeItem.alternative.fillStatus)
                          .withValues(alpha: 0.35),
                      borderStrokeWidth: 1.2,
                    ),
                  ],
                ),
              if (routePoints.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: routePoints,
                      strokeWidth: 9.5,
                      color: Colors.white.withValues(alpha: 0.92),
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                    Polyline(
                      points: routePoints,
                      strokeWidth: 6.8,
                      color: const Color(0xFF0E34B8),
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                    Polyline(
                      points: routePoints,
                      strokeWidth: 4.4,
                      color: const Color(0xFF2B63FF),
                      strokeCap: StrokeCap.round,
                      strokeJoin: StrokeJoin.round,
                    ),
                  ],
                ),
              MarkerLayer(markers: markers),
            ],
          ),
        ),
        Positioned(
          right: 8,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              MapConfig.googleTileSessionNotifier.value != null
                  ? '© Google Maps'
                  : switch (MapConfig.mapStyleNotifier.value) {
                      BaseMapLayerStyle.roadmap => '© Esri · OpenStreetMap',
                      BaseMapLayerStyle.campusDetail => '© OpenStreetMap · HOT',
                      BaseMapLayerStyle.satellite => '© Esri World Imagery',
                    },
              style: const TextStyle(
                fontSize: 9.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SeamlessTeardropPin extends StatelessWidget {
  final int rank;
  final Color color;
  final bool isSelected;
  final double width;
  final double height;

  const _SeamlessTeardropPin({
    required this.rank,
    required this.color,
    required this.isSelected,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _TeardropPainter(
        fillColor: color,
        strokeColor: isSelected ? AppColors.darkPill : Colors.white,
        strokeWidth: isSelected ? 2.6 : 2.2,
      ),
      child: Align(
        alignment: const Alignment(0, -0.26),
        child: Text(
          '$rank',
          style: AppTheme.mono(
            size: isSelected ? 16.5 : 13.5,
            weight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _TeardropPainter extends CustomPainter {
  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;

  const _TeardropPainter({
    required this.fillColor,
    required this.strokeColor,
    required this.strokeWidth,
  });

  Path _createTeardrop(Size size) {
    final w = size.width;
    final h = size.height;
    final r = w * 0.44;
    final cx = w / 2;
    final cy = r + 2;

    return Path()
      ..moveTo(cx, h - 1.5)
      ..cubicTo(
        cx - r * 0.25,
        h - r * 0.55,
        cx - r,
        cy + r * 0.52,
        cx - r,
        cy,
      )
      ..arcToPoint(
        Offset(cx + r, cy),
        radius: Radius.circular(r),
        largeArc: true,
      )
      ..cubicTo(
        cx + r,
        cy + r * 0.52,
        cx + r * 0.25,
        h - r * 0.55,
        cx,
        h - 1.5,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _createTeardrop(size);
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.32), 5, true);

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final borderPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _TeardropPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
