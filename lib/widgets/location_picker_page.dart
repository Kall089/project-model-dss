import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/config/map_config.dart';
import '../core/theme/app_theme.dart';
import '../data/place_search_service.dart';
import '../data/scenarios.dart';
import '../models/tps_alternative.dart';

class PickedLocation {
  final LatLng point;
  final String? address;

  const PickedLocation({required this.point, this.address});
}

Future<PickedLocation?> showLocationPicker(
  BuildContext context, {
  LatLng? initial,
  List<TpsAlternative> existing = const [],
}) {
  return Navigator.of(context).push<PickedLocation>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => LocationPickerPage(initial: initial, existing: existing),
    ),
  );
}

class LocationPickerPage extends StatefulWidget {
  final LatLng? initial;
  final List<TpsAlternative> existing;

  const LocationPickerPage({
    super.key,
    this.initial,
    this.existing = const [],
  });

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final MapController _mapCtrl = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  late LatLng _center;
  String? _address;
  bool _resolving = false;
  bool _searching = false;
  List<PlaceResult> _results = const [];
  Timer? _searchDebounce;
  Timer? _reverseDebounce;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _center = (init != null && Scenarios.isInsideJatinangor(init))
        ? init
        : Scenarios.jatinangorCenter;
    _resolveAddress();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _reverseDebounce?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    if (value.trim().length < 3) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _searchDebounce = Timer(const Duration(milliseconds: 450), () async {
      final found = await PlaceSearchService.search(value);
      if (!mounted || _searchCtrl.text != value) return;
      setState(() {
        _results = found;
        _searching = false;
      });
    });
  }

  void _pickResult(PlaceResult r) {
    _searchFocus.unfocus();
    setState(() {
      _center = r.point;
      _address = r.address.isEmpty ? r.name : r.address;
      _results = const [];
      _searchCtrl.text = r.name;
    });
    _mapCtrl.move(r.point, 17);
  }

  void _onMapMoved(MapCamera camera) {
    _center = camera.center;
    _reverseDebounce?.cancel();
    _reverseDebounce =
        Timer(const Duration(milliseconds: 600), _resolveAddress);
    setState(() {});
  }

  Future<void> _resolveAddress() async {
    final target = _center;
    setState(() => _resolving = true);
    final addr = await PlaceSearchService.reverse(target);
    if (!mounted || target != _center) return;
    setState(() {
      _address = addr;
      _resolving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapCtrl,
              options: MapOptions(
                initialCenter: _center,
                initialZoom: widget.initial != null ? 17 : 15,
                minZoom: Scenarios.mapMinZoom,
                maxZoom: Scenarios.mapMaxZoom,
                cameraConstraint: CameraConstraint.contain(
                  bounds: LatLngBounds(
                    Scenarios.boundsSouthWest,
                    Scenarios.boundsNorthEast,
                  ),
                ),
                onPositionChanged: (camera, hasGesture) {
                  if (hasGesture) {
                    _searchFocus.unfocus();
                    _onMapMoved(camera);
                  }
                },
                onMapEvent: (e) {
                  if (e is MapEventMoveEnd || e is MapEventFlingAnimationEnd) {
                    _onMapMoved(e.camera);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: MapConfig.tileUrl,
                  userAgentPackageName: 'id.jatinangor.dss.sampah',
                ),
                MarkerLayer(
                  markers: [
                    for (final t in widget.existing)
                      if (Scenarios.resolveCoordinates(t) != null)
                        Marker(
                          point: Scenarios.resolveCoordinates(t)!,
                          width: 30,
                          height: 30,
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.textMuted,
                                width: 1.2,
                              ),
                            ),
                            child: Text(
                              t.id,
                              style: AppTheme.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ],
            ),
          ),
          const IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: _CenterPin(),
              ),
            ),
          ),
          Positioned(
            top: topInset + 10,
            left: 14,
            right: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _RoundIconButton(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border:
                              Border.all(color: AppColors.border, width: 0.8),
                          boxShadow: AppTheme.softShadow,
                        ),
                        child: TextField(
                          controller: _searchCtrl,
                          focusNode: _searchFocus,
                          onChanged: _onSearchChanged,
                          textInputAction: TextInputAction.search,
                          style: const TextStyle(fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Cari tempat di Jatinangor',
                            filled: false,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 12),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                            suffixIcon: _searching
                                ? const Padding(
                                    padding: EdgeInsets.all(14),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_results.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 300),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border, width: 0.8),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: _results.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, indent: 16),
                      itemBuilder: (_, i) {
                        final r = _results[i];
                        return InkWell(
                          onTap: () => _pickResult(r),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (r.address.isNotEmpty)
                                  Text(
                                    r.address,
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
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 0,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 14),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border, width: 0.8),
                  boxShadow: AppTheme.softShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Titik lokasi TPS',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _resolving
                          ? 'Mencari alamat…'
                          : (_address ?? 'Alamat tidak ditemukan'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_center.latitude.toStringAsFixed(5)}, ${_center.longitude.toStringAsFixed(5)}',
                      style: AppTheme.mono(
                        size: 12,
                        weight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: Material(
                        color: AppColors.primaryBlue,
                        shape: const StadiumBorder(),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => Navigator.pop(
                            context,
                            PickedLocation(point: _center, address: _address),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Center(
                              child: Text(
                                'Pakai lokasi ini',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

class _CenterPin extends StatelessWidget {
  const _CenterPin();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primaryBlue,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
        ),
        Container(width: 2.5, height: 14, color: AppColors.primaryBlue),
        Container(
          width: 8,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundIconButton({required this.icon, required this.onTap});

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
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
