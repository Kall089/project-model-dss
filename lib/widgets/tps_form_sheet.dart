import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../data/road_routing_service.dart';
import '../data/scenarios.dart';
import '../data/tps_csv.dart';
import '../data/tps_csv_files.dart';
import '../models/tps_alternative.dart';
import '../state/dss_controller.dart';
import 'location_picker_page.dart';
import 'scenario_pill_bar.dart';

void showTpsFormSheet(
  BuildContext context, {
  TpsAlternative? existing,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (context, scrollCtrl) {
          return SingleChildScrollView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: TpsFormPanel(
              existing: existing,
              isModal: true,
            ),
          );
        },
      ),
    ),
  );
}

class TpsFormPanel extends StatefulWidget {
  final TpsAlternative? existing;
  final bool isModal;
  final VoidCallback? onSaved;

  const TpsFormPanel({
    super.key,
    this.existing,
    this.isModal = false,
    this.onSaved,
  });

  @override
  State<TpsFormPanel> createState() => _TpsFormPanelState();
}

class _TpsFormPanelState extends State<TpsFormPanel> {
  String? _error;
  bool _busy = false;

  late TextEditingController _codeCtrl;
  late TextEditingController _nameCtrl;
  late TextEditingController _areaCtrl;
  late TextEditingController _latCtrl;
  late TextEditingController _lonCtrl;
  late TextEditingController _distCtrl;

  late double _volume;
  late int _density;
  late int _congestion;
  String? _pickedAddress;
  bool _distanceFromApi = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController();
    _nameCtrl = TextEditingController();
    _areaCtrl = TextEditingController();
    _latCtrl = TextEditingController();
    _lonCtrl = TextEditingController();
    _distCtrl = TextEditingController();
    _populateFromExisting(widget.existing);
  }

  @override
  void didUpdateWidget(covariant TpsFormPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.existing?.id != widget.existing?.id) {
      _populateFromExisting(widget.existing);
    }
  }

  void _populateFromExisting(TpsAlternative? rawEx) {
    final ctrl = context.read<DssController>();
    final ex = rawEx != null ? (ctrl.baseAlternativeById(rawEx.id) ?? rawEx) : null;
    final coords = ex != null ? Scenarios.resolveCoordinates(ex) : null;

    _pickedAddress = null;
    _distanceFromApi = false;
    _error = null;
    _codeCtrl.text = ex?.id ?? ctrl.suggestNextCode();
    _nameCtrl.text = ex?.name ?? '';
    _areaCtrl.text = ex?.description ?? '';
    _latCtrl.text = coords != null ? coords.latitude.toString() : '';
    _lonCtrl.text = coords != null ? coords.longitude.toString() : '';
    _distCtrl.text = (ex?.c3Distance ?? 6.5).toStringAsFixed(1);
    _volume = ex?.c1Volume ?? 55.0;
    _density = (ex?.c2Density ?? 3).round();
    _congestion = (ex?.c4Congestion ?? 3).round();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _areaCtrl.dispose();
    _latCtrl.dispose();
    _lonCtrl.dispose();
    _distCtrl.dispose();
    super.dispose();
  }

  void _stepDistance(double delta) {
    final cur = double.tryParse(_distCtrl.text.replaceAll(',', '.')) ?? 6.5;
    final next = (cur + delta).clamp(0.5, 50.0);
    setState(() => _distCtrl.text = next.toStringAsFixed(1));
  }

  Future<void> _loadFromSingleCsv() async {
    final ctrl = context.read<DssController>();
    setState(() => _busy = true);
    try {
      final file = await TpsCsvFiles.pick();
      if (file == null || !mounted) return;
      final decoded = TpsCsv.decode(
        file.text,
        startingIndex: ctrl.baseAlternatives.length + 1,
      );
      if (decoded.length > 1) {
        await ctrl.importCsvAlternatives(decoded);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${decoded.length} TPS berhasil diimpor dari CSV.'),
          ),
        );
        if (widget.isModal) Navigator.pop(context);
        widget.onSaved?.call();
        return;
      }

      final tps = decoded.first;
      setState(() {
        _error = null;
        _codeCtrl.text = _isEdit ? widget.existing!.id : tps.id;
        _nameCtrl.text = tps.name;
        _areaCtrl.text = tps.description;
        _latCtrl.text = tps.latitude?.toString() ?? '';
        _lonCtrl.text = tps.longitude?.toString() ?? '';
        _distCtrl.text = tps.c3Distance.toStringAsFixed(1);
        _volume = tps.c1Volume;
        _density = tps.c2Density.round();
        _congestion = tps.c4Congestion.round();
        _pickedAddress = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is FormatException
              ? error.message
              : 'Berkas CSV gagal dibuka. Coba pilih ulang.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadCsv() async {
    final tps = widget.existing;
    final ctrl = context.read<DssController>();
    setState(() => _busy = true);
    try {
      final text = tps == null
          ? await rootBundle.loadString(TpsCsv.exampleAsset)
          : ctrl.exportTpsCsv(tps.id);
      await TpsCsvFiles.save(
        tps == null ? 'contoh_tps_5_kolom.csv' : 'tps_${tps.id}.csv',
        text,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Berkas CSV gagal diunduh. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final ctrl = context.read<DssController>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final code = _codeCtrl.text.trim().toUpperCase();
      final name = _nameCtrl.text.trim();
      if (code.isEmpty || name.isEmpty) {
        throw const FormatException('Isi kode dan nama TPS terlebih dahulu.');
      }
      final distance =
          double.tryParse(_distCtrl.text.trim().replaceAll(',', '.'));
      if (distance == null ||
          !distance.isFinite ||
          distance < 0.5 ||
          distance > 50) {
        throw const FormatException(
          'Jarak ke TPA harus antara 0,5 dan 50 km.',
        );
      }

      final lat = double.tryParse(_latCtrl.text.replaceAll(',', '.').trim());
      final lon = double.tryParse(_lonCtrl.text.replaceAll(',', '.').trim());

      final fullName =
          name.toLowerCase().startsWith('tps') ? name : 'TPS $name';

      final saved = TpsAlternative(
        id: code,
        name: fullName,
        description: _areaCtrl.text.trim(),
        isCampusArea: Scenarios.inferCampusZone(
          name: fullName,
          description: _areaCtrl.text.trim(),
          density: _density.toDouble(),
        ),
        latitude: (lat != null && lon != null) ? lat : null,
        longitude: (lat != null && lon != null) ? lon : null,
        c1Volume: _volume.roundToDouble(),
        c2Density: _density.toDouble(),
        c3Distance: distance,
        c4Congestion: _congestion.toDouble(),
      );

      await ctrl.upsertAlternative(saved, isNew: !_isEdit);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$fullName disimpan & urutan TOPSIS dihitung ulang.'),
        ),
      );
      if (widget.isModal) {
        Navigator.pop(context);
      } else {
        setState(() => _populateFromExisting(null));
      }
      widget.onSaved?.call();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is FormatException
              ? error.message
              : 'Data TPS gagal disimpan di perangkat. Coba lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await context
          .read<DssController>()
          .removeAlternative(widget.existing!.id);
      if (!mounted) return;
      if (widget.isModal) Navigator.pop(context);
      widget.onSaved?.call();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'TPS gagal dihapus dari perangkat.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<DssController>();
    final previewStatus = _volume >= 80
        ? FillStatus.kritis
        : (_volume >= 60 ? FillStatus.tinggi : FillStatus.normal);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.isModal) ...[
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
          const SizedBox(height: 14),
        ],
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isEdit)
                    Text(
                      'Klaster alternatif · ${widget.existing!.id}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Text(
                    _isEdit ? widget.existing!.name : 'Tambah TPS',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.isModal)
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: AppColors.textPrimary,
                  ),
                ),
              )
            else if (_isEdit)
              TextButton(
                onPressed: widget.onSaved,
                child: const Text('Mode tambah baru'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _loadFromSingleCsv,
              icon: const Icon(Icons.upload_file_rounded, size: 17),
              label: const Text('Unggah berkas CSV'),
            ),
            TextButton.icon(
              onPressed: _busy ? null : _downloadCsv,
              icon: const Icon(Icons.download_outlined, size: 17),
              label: Text(_isEdit ? 'Unduh CSV TPS' : 'Contoh CSV (5 kolom)'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            SizedBox(
              width: 92,
              child: TextField(
                controller: _codeCtrl,
                enabled: !_isEdit,
                decoration: const InputDecoration(labelText: 'Kode'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama TPS',
                  hintText: 'TPS Cibeusi',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _areaCtrl,
          decoration: const InputDecoration(
            labelText: 'Desa atau kawasan',
            hintText: 'Sekitar Cibeusi, Jatinangor',
          ),
        ),
        const SizedBox(height: 14),
        _buildLocationTile(context, ctrl),
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Volume aktual sampah (C1 · Benefit)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
            FillStatusBadge(status: previewStatus),
            const SizedBox(width: 8),
            Text(
              '${_volume.round()}%',
              style: AppTheme.mono(size: 18, weight: FontWeight.w900),
            ),
          ],
        ),
        Slider(
          value: _volume,
          min: 0,
          max: 100,
          divisions: 100,
          onChanged: (v) => setState(() => _volume = v),
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '0% kosong',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
            Text(
              '80% kritis',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
            Text(
              '100% penuh',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Kepadatan penduduk sekitar TPS (C2 · Benefit)',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        _ScaleFivePicker(
          selected: _density,
          onChanged: (v) => setState(() => _density = v),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Jarak tempuh ke TPA (C3 · Cost)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ),
            if (_distanceFromApi)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Otomatis API Rute',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton.outlined(
              onPressed: () => _stepDistance(-0.5),
              icon: const Icon(Icons.remove),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _distCtrl,
                textAlign: TextAlign.center,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: AppTheme.mono(size: 17),
                decoration: const InputDecoration(suffixText: 'km'),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.outlined(
              onPressed: () => _stepDistance(0.5),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Tingkat aksesibilitas jalan (C4 · Cost)',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        _ScaleFivePicker(
          selected: _congestion,
          onChanged: (v) => setState(() => _congestion = v),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 13),
            ),
          ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            if (_isEdit && ctrl.baseAlternatives.length > 2) ...[
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                ),
                onPressed: _busy ? null : _remove,
                icon: const Icon(Icons.delete_outline, size: 19),
                label: const Text(
                  'Hapus TPS',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: _busy ? null : _save,
                child: Text(
                  _isEdit ? 'Simpan & hitung ulang' : 'Simpan TPS',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLocationTile(BuildContext context, DssController ctrl) {
    final lat = double.tryParse(_latCtrl.text.replaceAll(',', '.').trim());
    final lon = double.tryParse(_lonCtrl.text.replaceAll(',', '.').trim());
    final hasPoint = lat != null && lon != null;

    Future<void> pick() async {
      final picked = await showLocationPicker(
        context,
        initial: hasPoint ? LatLng(lat, lon) : null,
        existing: ctrl.alternatives,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _latCtrl.text = picked.point.latitude.toStringAsFixed(6);
        _lonCtrl.text = picked.point.longitude.toStringAsFixed(6);
        _pickedAddress = picked.address;
        if (_areaCtrl.text.trim().isEmpty && picked.address != null) {
          _areaCtrl.text = picked.address!.split(',').take(2).join(',').trim();
        }
      });
      final routeKm =
          await RoadRoutingService.fetchDrivingDistanceKm(picked.point);
      if (!mounted) return;
      setState(() {
        _distCtrl.text = routeKm.toStringAsFixed(1);
        _distanceFromApi = true;
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lokasi di peta',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: pick,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                children: [
                  Icon(
                    hasPoint
                        ? Icons.location_on_rounded
                        : Icons.add_location_alt_outlined,
                    size: 22,
                    color:
                        hasPoint ? AppColors.primaryBlue : AppColors.textMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasPoint
                              ? (_pickedAddress ?? 'Titik sudah dipilih')
                              : 'Pilih titik di peta',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasPoint
                              ? '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}'
                              : 'Cari tempat di Jatinangor atau geser peta',
                          style: hasPoint
                              ? AppTheme.mono(
                                  size: 11.5,
                                  weight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                )
                              : const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                        ),
                      ],
                    ),
                  ),
                  if (hasPoint)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Hapus titik',
                      onPressed: () => setState(() {
                        _latCtrl.clear();
                        _lonCtrl.clear();
                        _pickedAddress = null;
                      }),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    )
                  else
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textMuted,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScaleFivePicker extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _ScaleFivePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (i) {
        final val = i + 1;
        final active = val == selected;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < 4 ? 8 : 0),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onChanged(val),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? AppColors.primaryBlue : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: active ? AppColors.primaryBlue : AppColors.border,
                  ),
                ),
                child: Text(
                  '$val',
                  style: AppTheme.mono(
                    size: 15,
                    color: active ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
