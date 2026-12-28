import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
import '../../core/theme/sonara_motion.dart';
import '../../core/theme/sonara_tokens.dart';
import 'map_ridecheck_provider.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final MapController _mapCtrl = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  final GlobalKey _stickerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _locateAndCenter(showFeedback: false);
    });
  }

  Future<void> _locateAndCenter({required bool showFeedback}) async {
    final before = ref.read(mapRideCheckProvider).userPosition;
    final err = await ref.read(mapRideCheckProvider.notifier).locateMe();
    if (!mounted) return;
    if (err != null) {
      if (showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
      return;
    }
    final after = ref.read(mapRideCheckProvider).userPosition;
    if (after != before || showFeedback) {
      _mapCtrl.move(after, 15.0);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _tileUrl(String layer) {
    switch (layer) {
      case 'satellite':
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
      case 'dark':
        return 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}@2x.png';
      default:
        return 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png';
    }
  }

  void _cycleLayer() {
    final settings = ref.read(sonaraSettingsProvider);
    const order = ['dark', 'standard', 'satellite'];
    final next = order[(order.indexOf(settings.mapLayer) + 1) % order.length];
    ref
        .read(sonaraSettingsProvider.notifier)
        .update(settings.copyWith(mapLayer: next));
  }

  Future<void> _cycleVoice() async {
    final settings = ref.read(sonaraSettingsProvider);
    const order = ['on', 'alerts', 'off'];
    final next = order[(order.indexOf(settings.mapVoice) + 1) % order.length];
    await ref
        .read(sonaraSettingsProvider.notifier)
        .update(settings.copyWith(mapVoice: next));
    if (next == 'on') {
      await ref
          .read(mapRideCheckProvider.notifier)
          .speakGuidance('Suara navigasi aktif', next);
    }
    if (!mounted) return;
    final label = next == 'on'
        ? 'Suara navigasi aktif'
        : next == 'alerts'
            ? 'Hanya peringatan suara'
            : 'Suara navigasi dimatikan';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(label)));
  }

  String _fmtDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _openAddVehicleModal() async {
    final nameCtrl = TextEditingController();
    final plateCtrl = TextEditingController();
    final odoCtrl = TextEditingController(text: '0');
    String selectedType = 'Motor';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final scheme = Theme.of(ctx).colorScheme;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(ctx).dividerColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Tambah Kendaraan',
                          style: Theme.of(ctx)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'Motor',
                          icon: Icon(Icons.two_wheeler_rounded, size: 17),
                          label: Text('Motor'),
                        ),
                        ButtonSegment(
                          value: 'Mobil',
                          icon: Icon(Icons.directions_car_rounded, size: 17),
                          label: Text('Mobil'),
                        ),
                      ],
                      selected: {selectedType},
                      onSelectionChanged: (s) =>
                          setSheetState(() => selectedType = s.first),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: selectedType == 'Motor'
                            ? 'Nama motor (mis. Vario 160)'
                            : 'Nama mobil (mis. Brio RS)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: plateCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              labelText: 'Plat nomor (opsional)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: odoCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Odometer (km)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          if (nameCtrl.text.trim().isEmpty) return;
                          final odo =
                              int.tryParse(odoCtrl.text.trim()) ?? 0;
                          await ref
                              .read(mapRideCheckProvider.notifier)
                              .addVehicle(
                                name: nameCtrl.text,
                                type: selectedType,
                                plate: plateCtrl.text,
                                odometerKm: odo,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('Simpan ke Garasi'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openSpotComposer() async {
    final placeCtrl = TextEditingController(
      text: ref.read(mapRideCheckProvider).destination?.name ?? '',
    );
    final captionCtrl = TextEditingController();
    String pickedPath = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final scheme = Theme.of(ctx).colorScheme;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Theme.of(ctx).dividerColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Tambah Foto Spot',
                          style: Theme.of(ctx)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        final picker = ImagePicker();
                        final x = await picker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 85,
                        );
                        if (x != null) {
                          setSheetState(() => pickedPath = x.path);
                        }
                      },
                      child: Container(
                        height: 120,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: alphaColor(scheme.primary, 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: alphaColor(scheme.primary, 0.35),
                          ),
                        ),
                        child: pickedPath.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: Image.file(
                                  File(pickedPath),
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_rounded,
                                    color: scheme.primary,
                                    size: 26,
                                  ),
                                  const SizedBox(height: 6),
                                  const Text('Pilih foto dari galeri'),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: placeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama tempat',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: captionCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan singkat',
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          final song = ref
                                  .read(audioEngineProvider)
                                  .currentTrack
                                  ?.title ??
                              'Sonara';
                          await ref
                              .read(mapRideCheckProvider.notifier)
                              .addMomentSpot(
                                place: placeCtrl.text,
                                caption: captionCtrl.text,
                                photoPath: pickedPath,
                                songTitle: song,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('Simpan Pin di Peta'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openGarageSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer(
          builder: (ctx, ref, _) {
            final mapState = ref.watch(mapRideCheckProvider);
            final settings = ref.watch(sonaraSettingsProvider);
            final veh = mapState.activeVehicle;
            final scheme = Theme.of(ctx).colorScheme;
            return Container(
              height: MediaQuery.of(ctx).size.height * 0.72,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Theme.of(ctx).dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Garasi & Servis',
                        style: Theme.of(ctx)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      FilledButton.tonalIcon(
                        onPressed: _openAddVehicleModal,
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Tambah'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      FilterChip(
                        label: Text(
                          settings.rideAutoTrack
                              ? 'Auto-Track aktif'
                              : 'Auto-Track mati',
                        ),
                        selected: settings.rideAutoTrack,
                        onSelected: (v) => ref
                            .read(sonaraSettingsProvider.notifier)
                            .update(settings.copyWith(rideAutoTrack: v)),
                      ),
                      const Spacer(),
                      if (veh != null)
                        TextButton.icon(
                          onPressed: () => ref
                              .read(mapRideCheckProvider.notifier)
                              .removeVehicle(veh.id),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 16),
                          label: const Text('Hapus'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (veh == null)
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.two_wheeler_rounded,
                                size: 42,
                                color: alphaColor(scheme.onSurface, 0.35),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Garasi masih kosong',
                                style: Theme.of(ctx)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tambahkan motor atau mobil kamu sendiri untuk mencatat odometer dan pengingat servis.',
                                textAlign: TextAlign.center,
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: _openAddVehicleModal,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Tambah Kendaraan'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: mapState.vehicles.map((v) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              avatar: Icon(
                                v.type == 'Mobil'
                                    ? Icons.directions_car_rounded
                                    : Icons.two_wheeler_rounded,
                                size: 16,
                              ),
                              label: Text('${v.name} · ${v.odometerKm} km'),
                              selected: v.id == veh.id,
                              onSelected: (_) => ref
                                  .read(mapRideCheckProvider.notifier)
                                  .selectVehicle(v.id),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (veh.plate.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${veh.type} · ${veh.plate} · ${veh.odometerKm} km',
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.separated(
                        itemCount: veh.parts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final p = veh.parts[idx];
                          final pct = p.healthPercent(veh.odometerKm);
                          final rem = p.remainingKm(veh.odometerKm);
                          final barColor = rem <= 300
                              ? Colors.redAccent
                              : rem <= 800
                                  ? Colors.amber
                                  : const Color(0xFF10B981);
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Theme.of(ctx).dividerColor,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        p.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        ref
                                            .read(mapRideCheckProvider.notifier)
                                            .logServicePart(p.id);
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Servis ${p.name} dicatat di ${veh.odometerKm} km',
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text('Catat Servis'),
                                    ),
                                  ],
                                ),
                                LinearProgressIndicator(
                                  value: pct,
                                  color: barColor,
                                  minHeight: 6,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  rem > 0
                                      ? 'Sisa $rem km lagi (interval ${p.intervalKm} km)'
                                      : 'Sudah jatuh tempo servis',
                                  style: Theme.of(ctx)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openStickerSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer(
          builder: (ctx, ref, _) {
            final mapState = ref.watch(mapRideCheckProvider);
            final scheme = Theme.of(ctx).colorScheme;
            final vehName = mapState.activeVehicle?.name ?? 'Perjalanan';
            return Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Theme.of(ctx).dividerColor),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Stiker Rute Transparan',
                    style: Theme.of(ctx)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  RepaintBoundary(
                    key: _stickerKey,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: mapState.stickerStyle == 'kartu'
                            ? const Color(0xCC12141A)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: mapState.stickerStyle == 'neon'
                              ? const Color(0xFFFF8C38)
                              : Colors.white24,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RideCheck · $vehName',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFFF8C38),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${mapState.recordedKm.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                _fmtDuration(mapState.recordedSeconds),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                '${mapState.topSpeedKmh.round()} km/j',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: ['minimal', 'neon', 'kartu'].map((st) {
                      return ChoiceChip(
                        label: Text(st[0].toUpperCase() + st.substring(1)),
                        selected: mapState.stickerStyle == st,
                        onSelected: (_) => ref
                            .read(mapRideCheckProvider.notifier)
                            .setStickerStyle(st),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        try {
                          final boundary = _stickerKey.currentContext
                              ?.findRenderObject() as RenderRepaintBoundary?;
                          if (boundary != null) {
                            final image =
                                await boundary.toImage(pixelRatio: 3.0);
                            final bytes = await image.toByteData(
                              format: ui.ImageByteFormat.png,
                            );
                            if (bytes != null) {
                              final dir = await getTemporaryDirectory();
                              final file = File(
                                '${dir.path}/sonara_ride_sticker_${DateTime.now().millisecondsSinceEpoch}.png',
                              );
                              await file
                                  .writeAsBytes(bytes.buffer.asUint8List());
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text('Stiker tersimpan: ${file.path}'),
                                  ),
                                );
                              }
                            }
                          }
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Ekspor Stiker PNG'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _onTapFilterChip(String key) {
    final notifier = ref.read(mapRideCheckProvider.notifier);
    notifier.setActiveFilter(key);
    if (key == 'kafe') {
      notifier.searchPlaces('Kafe', asNearbyPois: true);
    } else if (key == 'bengkel') {
      notifier.searchPlaces('Bengkel', asNearbyPois: true);
    } else if (key == 'spbu') {
      notifier.searchPlaces('SPBU', asNearbyPois: true);
    } else if (key == 'kampus') {
      notifier.searchPlaces('Kampus', asNearbyPois: true);
    } else if (key == 'spot') {
      _openSpotComposer();
    } else {
      _searchCtrl.clear();
      notifier.searchPlaces('', asNearbyPois: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(mapRideCheckProvider);
    final settings = ref.watch(sonaraSettingsProvider);
    final isDesktop = MediaQuery.of(context).size.width >= 1024;
    final topPad = MediaQuery.of(context).padding.top + 56;
    final bottomOffset = mapState.navigating ? 20.0 : (isDesktop ? 104.0 : 104.0);
    const accent = Color(0xFFFF8C38);
    const darkSurface = Color(0xEB141822);

    return Scaffold(
      backgroundColor: const Color(0xFF0E1118),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: mapState.userPosition,
              initialZoom: 13.5,
            ),
            children: [
              TileLayer(
                urlTemplate: _tileUrl(settings.mapLayer),
                userAgentPackageName: 'com.sonara.sonara',
                retinaMode: true,
              ),
              if (mapState.routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: mapState.routePoints,
                      strokeWidth: 5,
                      color: accent,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: mapState.userPosition,
                    width: 24,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
                  if (mapState.destination != null)
                    Marker(
                      point: LatLng(
                        mapState.destination!.lat,
                        mapState.destination!.lng,
                      ),
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: accent,
                        size: 36,
                      ),
                    ),
                  ...mapState.nearbyPois.map(
                    (poi) => Marker(
                      point: LatLng(poi.lat, poi.lng),
                      width: 34,
                      height: 34,
                      child: GestureDetector(
                        onTap: () => ref
                            .read(mapRideCheckProvider.notifier)
                            .selectDestination(poi),
                        child: Tooltip(
                          message: '${poi.name}\n${poi.subtitle}',
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.place_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ...mapState.spots.map(
                    (sp) => Marker(
                      point: LatLng(sp.lat, sp.lng),
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${sp.place}: ${sp.caption}'),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: accent, width: 2),
                            color: const Color(0xFF1A1F2C),
                          ),
                          child: ClipOval(
                            child: sp.photoPath.isNotEmpty
                                ? Image.file(
                                    File(sp.photoPath),
                                    fit: BoxFit.cover,
                                  )
                                : const Icon(
                                    Icons.photo_camera_rounded,
                                    color: accent,
                                    size: 18,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Top Area: Navigation Banner OR Google Maps-style Search + Filter Chips
          Positioned(
            top: topPad,
            left: isDesktop ? 84 : 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mapState.navigating && mapState.destination != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xEE144A34),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0x5510B981)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.turn_right_rounded,
                            color: Color(0xFF34D399), size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mapState.nextTurnInstruction,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${mapState.routeDistanceKm.toStringAsFixed(1)} km · ${mapState.routeEtaMinutes} mnt',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // Floating Liquid Glass search bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(
                        sigmaX: settings.glassBlur ? 22 : 0,
                        sigmaY: settings.glassBlur ? 22 : 0,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: alphaColor(const Color(0xFF141822), 0.78),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: alphaColor(Colors.white, 0.16),
                            width: 0.9,
                          ),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 14),
                            const Icon(Icons.search_rounded,
                                color: Colors.white70, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchCtrl,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14),
                                decoration: const InputDecoration(
                                  hintText: 'Cari tujuan atau spot belajar',
                                  hintStyle: TextStyle(color: Colors.white54),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  filled: false,
                                  isDense: true,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 12),
                                ),
                                onChanged: (v) => ref
                                    .read(mapRideCheckProvider.notifier)
                                    .searchPlacesDebounced(v),
                                onSubmitted: (v) => ref
                                    .read(mapRideCheckProvider.notifier)
                                    .searchPlaces(v),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Suara Navigasi',
                              onPressed: _cycleVoice,
                              icon: Icon(
                                settings.mapVoice == 'off'
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                                size: 20,
                                color: settings.mapVoice == 'off'
                                    ? Colors.white54
                                    : accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Horizontal filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in const [
                          ('terdekat', 'Terdekat'),
                          ('kafe', 'Kafe'),
                          ('bengkel', 'Bengkel'),
                          ('spbu', 'SPBU'),
                          ('kampus', 'Kampus'),
                          ('spot', 'Foto Spot'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => _onTapFilterChip(f.$1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: mapState.activeFilter == f.$1
                                      ? accent
                                      : darkSurface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: mapState.activeFilter == f.$1
                                        ? accent
                                        : Colors.white12,
                                  ),
                                ),
                                child: Text(
                                  f.$2,
                                  style: TextStyle(
                                    color: mapState.activeFilter == f.$1
                                        ? Colors.white
                                        : Colors.white70,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (mapState.searchResults.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xF5141822),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          children: mapState.searchResults.map((p) {
                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.place_rounded,
                                  color: accent, size: 20),
                              title: Text(
                                p.name,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                p.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white54),
                              ),
                              onTap: () async {
                                await ref
                                    .read(mapRideCheckProvider.notifier)
                                    .selectDestination(p);
                                _mapCtrl.move(LatLng(p.lat, p.lng), 13.5);
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),

          // Right Floating Circular Controls (Layer & GPS)
          Positioned(
            right: 16,
            bottom: bottomOffset +
                (mapState.destination != null && !mapState.navigating
                    ? 196
                    : 64),
            child: Column(
              children: [
                _circleMapBtn(
                  icon: Icons.layers_outlined,
                  tooltip: 'Ganti Layer Peta',
                  onTap: _cycleLayer,
                ),
                const SizedBox(height: 10),
                _circleMapBtn(
                  icon: Icons.my_location_rounded,
                  tooltip: 'Lokasi Saya',
                  onTap: () => _locateAndCenter(showFeedback: true),
                ),
              ],
            ),
          ),

          // Bottom Panel: Active Navigation ETA Card OR Detail Lokasi Sheet OR Quick RideCheck Bar
          Positioned(
            left: isDesktop ? 84 : 16,
            right: 16,
            bottom: bottomOffset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (mapState.activeSafetyAlert != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xF51A0D10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFFA2D48),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.shield_rounded,
                              color: Color(0xFFFA2D48),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                mapState.activeSafetyAlert!.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          mapState.activeSafetyAlert!.message,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => ref
                                  .read(mapRideCheckProvider.notifier)
                                  .dismissSafetyAlert(),
                              icon: const Icon(Icons.check_circle_rounded, size: 16),
                              label: const Text('Saya Aman'),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white30),
                              ),
                              onPressed: () async {
                                final p = mapState.userPosition;
                                final link =
                                    'https://maps.google.com/?q=${p.latitude.toStringAsFixed(6)},${p.longitude.toStringAsFixed(6)}';
                                await Clipboard.setData(ClipboardData(text: link));
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Tautan lokasi darurat disalin ke clipboard.'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.share_location_rounded, size: 16),
                              label: const Text('Bagikan Lokasi'),
                            ),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFFA2D48),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                final uri = Uri.parse('tel:112');
                                try {
                                  await launchUrl(uri);
                                } catch (_) {}
                              },
                              icon: const Icon(Icons.call_rounded, size: 16),
                              label: const Text('Darurat 112'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                if (mapState.recording)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: darkSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.redAccent),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.fiber_manual_record,
                            color: Colors.redAccent, size: 10),
                        const SizedBox(width: 8),
                        Text(
                          '${mapState.recordedKm.toStringAsFixed(2)} km · ${_fmtDuration(mapState.recordedSeconds)} · ${mapState.topSpeedKmh.round()} km/j',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),

                if (mapState.navigating && mapState.destination != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: darkSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${mapState.routeEtaMinutes} mnt · ${mapState.routeDistanceKm.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                mapState.activeVehicle != null
                                    ? '${mapState.activeVehicle!.name} · ${mapState.destination!.name}'
                                    : mapState.destination!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                          ),
                          onPressed: () => ref
                              .read(mapRideCheckProvider.notifier)
                              .stopNavigation(),
                          child: const Text('Henti'),
                        ),
                      ],
                    ),
                  )
                else if (mapState.destination != null)
                  // Google Maps-style Detail Lokasi Bottom Sheet with Vehicle Picker
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    decoration: BoxDecoration(
                      color: darkSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mapState.destination!.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${mapState.routeDistanceKm.toStringAsFixed(1)} km · ${mapState.routeEtaMinutes} mnt',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12.5,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => ref
                                  .read(mapRideCheckProvider.notifier)
                                  .clearDestination(),
                              icon: const Icon(Icons.close_rounded,
                                  color: Colors.white60, size: 20),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Vehicle selector right before starting route
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final v in mapState.vehicles)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    avatar: Icon(
                                      v.type == 'Mobil'
                                          ? Icons.directions_car_rounded
                                          : Icons.two_wheeler_rounded,
                                      size: 15,
                                    ),
                                    label: Text(v.name),
                                    selected:
                                        mapState.activeVehicle?.id == v.id,
                                    onSelected: (_) => ref
                                        .read(mapRideCheckProvider.notifier)
                                        .selectVehicle(v.id),
                                  ),
                                ),
                              ActionChip(
                                avatar: const Icon(Icons.add_rounded, size: 16),
                                label: Text(mapState.vehicles.isEmpty
                                    ? 'Tambah kendaraan'
                                    : 'Tambah'),
                                onPressed: _openAddVehicleModal,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: accent,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => ref
                                    .read(mapRideCheckProvider.notifier)
                                    .startNavigation(settings.mapVoice),
                                icon: const Icon(Icons.navigation_rounded,
                                    size: 17),
                                label: const Text('Mulai Rute'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white24),
                              ),
                              onPressed: _openSpotComposer,
                              icon: const Icon(Icons.add_a_photo_outlined,
                                  size: 17),
                              label: const Text('Foto Spot'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else
                  // Compact RideCheck action strip peeking above nav bar
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _mapChip(
                          icon: mapState.recording
                              ? Icons.stop_circle_rounded
                              : Icons.radio_button_checked_rounded,
                          label:
                              mapState.recording ? 'Stop Rekam' : 'Rekam Rute',
                          active: mapState.recording,
                          onTap: () => ref
                              .read(mapRideCheckProvider.notifier)
                              .toggleRideRecording(),
                        ),
                        const SizedBox(width: 8),
                        _mapChip(
                          icon: Icons.two_wheeler_rounded,
                          label: mapState.activeVehicle != null
                              ? 'Garasi (${mapState.activeVehicle!.name})'
                              : 'Garasi',
                          onTap: _openGarageSheet,
                        ),
                        const SizedBox(width: 8),
                        _mapChip(
                          icon: Icons.auto_awesome_outlined,
                          label: 'Stiker',
                          onTap: _openStickerSheet,
                        ),
                        const SizedBox(width: 8),
                        _mapChip(
                          icon: Icons.add_a_photo_outlined,
                          label: 'Foto Spot',
                          onTap: _openSpotComposer,
                        ),
                        const SizedBox(width: 8),
                        _mapChip(
                          icon: Icons.health_and_safety_rounded,
                          label: 'Uji Keselamatan',
                          active: mapState.activeSafetyAlert != null,
                          onTap: () => ref
                              .read(mapRideCheckProvider.notifier)
                              .triggerTestSafetyCheck(),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleMapBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: SonaraPressable(
        onTap: onTap,
        pressScale: 0.90,
        child: ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: alphaColor(const Color(0xFF141822), 0.78),
                shape: BoxShape.circle,
                border: Border.all(
                  color: alphaColor(Colors.white, 0.16),
                  width: 0.9,
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mapChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return SonaraPressable(
      onTap: onTap,
      pressScale: 0.94,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: active
                  ? const Color(0xFFFF8C38)
                  : alphaColor(const Color(0xFF141822), 0.78),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: active
                    ? const Color(0xFFFFA96B)
                    : alphaColor(Colors.white, 0.16),
                width: 0.9,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
