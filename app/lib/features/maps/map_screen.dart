import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/services/audio_engine_service.dart';
import '../../core/theme/settings_provider.dart';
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
      default:
        return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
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
                margin: const EdgeInsets.all(14),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Tambah Foto Spot',
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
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
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: alphaColor(scheme.primary, 0.35),
                          ),
                        ),
                        child: pickedPath.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(15),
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
                                    size: 28,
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
                        labelText: 'Nama tempat (mis. Gunung Bromo)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: captionCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Caption momen',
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
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Garasi & Pengingat Servis',
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      FilterChip(
                        label: Text(
                          settings.rideAutoTrack
                              ? 'Auto-Track ON'
                              : 'Auto-Track OFF',
                        ),
                        selected: settings.rideAutoTrack,
                        onSelected: (v) => ref
                            .read(sonaraSettingsProvider.notifier)
                            .update(settings.copyWith(rideAutoTrack: v)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: mapState.vehicles.map((v) {
                      return ChoiceChip(
                        label: Text('${v.name} (${v.odometerKm} km)'),
                        selected: v.id == veh.id,
                        onSelected: (_) => ref
                            .read(mapRideCheckProvider.notifier)
                            .selectVehicle(v.id),
                      );
                    }).toList(),
                  ),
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
                                        fontWeight: FontWeight.w700,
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
                                minHeight: 7,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                rem > 0
                                    ? 'Sisa $rem km lagi (interval ${p.intervalKm} km)'
                                    : 'Sudah jatuh tempo servis',
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                            ],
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
            return Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Stiker Rute Transparan',
                    style: Theme.of(ctx).textTheme.titleMedium,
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
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: mapState.stickerStyle == 'neon'
                              ? const Color(0xFFFF7A1A)
                              : Colors.white30,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SONARA RIDECHECK • ${mapState.activeVehicle.name}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFFF7A1A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${mapState.recordedKm.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                _fmtDuration(mapState.recordedSeconds),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${mapState.topSpeedKmh.round()} km/j',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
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
                        label: Text(st.toUpperCase()),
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
                            final image = await boundary.toImage(pixelRatio: 3.0);
                            final bytes = await image.toByteData(
                              format: ui.ImageByteFormat.png,
                            );
                            if (bytes != null) {
                              final dir = await getTemporaryDirectory();
                              final file = File(
                                '${dir.path}/sonara_ride_sticker_${DateTime.now().millisecondsSinceEpoch}.png',
                              );
                              await file.writeAsBytes(bytes.buffer.asUint8List());
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text('Stiker PNG tersimpan: ${file.path}'),
                                  ),
                                );
                              }
                            }
                          }
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.download_rounded),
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

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(mapRideCheckProvider);
    final settings = ref.watch(sonaraSettingsProvider);
    final isDesktop = MediaQuery.of(context).size.width >= 1024;
    final topPad = MediaQuery.of(context).padding.top + 64;

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: mapState.userPosition,
              initialZoom: 13.0,
            ),
            children: [
              TileLayer(
                urlTemplate: _tileUrl(settings.mapLayer),
                userAgentPackageName: 'id.sonara.app',
                tileBuilder: settings.mapLayer == 'dark'
                    ? (context, tileWidget, tile) => ColorFiltered(
                          colorFilter: const ColorFilter.matrix(<double>[
                            -0.85, 0, 0, 0, 235,
                            0, -0.85, 0, 0, 235,
                            0, 0, -0.80, 0, 240,
                            0, 0, 0, 1, 0,
                          ]),
                          child: tileWidget,
                        )
                    : null,
              ),
              if (mapState.routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: mapState.routePoints,
                      strokeWidth: 5,
                      color: const Color(0xFFFF7A1A),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: mapState.userPosition,
                    width: 28,
                    height: 28,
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
                        color: Color(0xFFFF7A1A),
                        size: 36,
                      ),
                    ),
                  if (mapState.showWorkshops)
                    ...partnerWorkshops.map(
                      (w) => Marker(
                        point: LatLng(w.lat, w.lng),
                        width: 36,
                        height: 36,
                        child: Tooltip(
                          message: '${w.name}\n${w.address}',
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.build_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ...mapState.spots.map(
                    (sp) => Marker(
                      point: LatLng(sp.lat, sp.lng),
                      width: 46,
                      height: 46,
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
                            border: Border.all(
                              color: const Color(0xFFFFB020),
                              width: 2.5,
                            ),
                            color: const Color(0xFF1E222B),
                          ),
                          child: ClipOval(
                            child: sp.photoPath.isNotEmpty
                                ? Image.file(
                                    File(sp.photoPath),
                                    fit: BoxFit.cover,
                                  )
                                : const Icon(
                                    Icons.photo_camera_rounded,
                                    color: Colors.amber,
                                    size: 20,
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

          // Top Search Bar & Turn-by-Turn Banner
          Positioned(
            top: topPad,
            left: isDesktop ? 82 : 14,
            right: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mapState.navigating && mapState.destination != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xEE10B981),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.turn_right_rounded, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${mapState.nextTurnInstruction} (${mapState.routeEtaMinutes} mnt)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => ref
                              .read(mapRideCheckProvider.notifier)
                              .stopNavigation(),
                          child: const Text(
                            'Henti',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xE614161D),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      const Icon(Icons.search_rounded, color: Colors.white70),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Cari tujuan (Bromo, Kuta, dll.)...',
                            hintStyle: TextStyle(color: Colors.white54),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            filled: false,
                          ),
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
                          color: settings.mapVoice == 'off'
                              ? Colors.white54
                              : const Color(0xFFFF7A1A),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ganti Layer Peta',
                        onPressed: _cycleLayer,
                        icon: const Icon(
                          Icons.layers_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                if (mapState.searchResults.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xF214161D),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: mapState.searchResults.map((p) {
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.place_rounded,
                            color: Color(0xFFFF7A1A),
                          ),
                          title: Text(
                            p.name,
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            p.subtitle,
                            style: const TextStyle(color: Colors.white60),
                          ),
                          onTap: () async {
                            await ref
                                .read(mapRideCheckProvider.notifier)
                                .selectDestination(p);
                            _mapCtrl.move(LatLng(p.lat, p.lng), 12.5);
                          },
                        );
                      }).toList(),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Live RideCheck Telemetry HUD
          if (mapState.recording)
            Positioned(
              top: topPad + 72,
              left: isDesktop ? 82 : 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xEE14161D),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.redAccent),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.fiber_manual_record,
                        color: Colors.redAccent, size: 12),
                    const SizedBox(width: 8),
                    Text(
                      '${mapState.recordedKm.toStringAsFixed(2)} km • ${_fmtDuration(mapState.recordedSeconds)} • ${mapState.topSpeedKmh.round()} km/j',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Bottom Action Bar (RideCheck + Foto Spot + GPS + Nav Start)
          Positioned(
            left: isDesktop ? 82 : 14,
            right: 14,
            bottom: 18,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (mapState.destination != null && !mapState.navigating)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xEE14161D),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mapState.destination!.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${mapState.routeDistanceKm.toStringAsFixed(1)} km • ${mapState.routeEtaMinutes} menit',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: () => ref
                              .read(mapRideCheckProvider.notifier)
                              .startNavigation(settings.mapVoice),
                          child: const Text('Mulai'),
                        ),
                        IconButton(
                          onPressed: () => ref
                              .read(mapRideCheckProvider.notifier)
                              .clearDestination(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _mapChip(
                        icon: mapState.recording
                            ? Icons.stop_circle_rounded
                            : Icons.radio_button_checked_rounded,
                        label: mapState.recording ? 'Stop Rekam' : 'Rekam Rute',
                        active: mapState.recording,
                        onTap: () => ref
                            .read(mapRideCheckProvider.notifier)
                            .toggleRideRecording(),
                      ),
                      const SizedBox(width: 8),
                      _mapChip(
                        icon: Icons.two_wheeler_rounded,
                        label: 'Garasi',
                        onTap: _openGarageSheet,
                      ),
                      const SizedBox(width: 8),
                      _mapChip(
                        icon: Icons.build_rounded,
                        label: 'Bengkel',
                        active: mapState.showWorkshops,
                        onTap: () => ref
                            .read(mapRideCheckProvider.notifier)
                            .toggleWorkshops(),
                      ),
                      const SizedBox(width: 8),
                      _mapChip(
                        icon: Icons.auto_awesome_rounded,
                        label: 'Stiker',
                        onTap: _openStickerSheet,
                      ),
                      const SizedBox(width: 8),
                      _mapChip(
                        icon: Icons.add_a_photo_rounded,
                        label: 'Foto Spot',
                        onTap: _openSpotComposer,
                      ),
                      const SizedBox(width: 8),
                      _mapChip(
                        icon: Icons.my_location_rounded,
                        label: 'GPS',
                        onTap: () => _locateAndCenter(showFeedback: true),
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

  Widget _mapChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFF7A1A) : const Color(0xE614161D),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white12),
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
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
