import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/services/sonara_vault.dart';

class MapDestination {
  final String id;
  final String name;
  final String subtitle;
  final double lat;
  final double lng;
  final String category;

  const MapDestination({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.lat,
    required this.lng,
    this.category = 'tempat',
  });
}

class NavStep {
  final String instruction;
  final double distanceMeters;
  final LatLng location;

  const NavStep({
    required this.instruction,
    required this.distanceMeters,
    required this.location,
  });
}

class RideCheckSafetyAlert {
  final String reason; // 'long_stop' | 'off_route' | 'hard_brake' | 'test'
  final String title;
  final String message;
  final DateTime triggeredAt;

  const RideCheckSafetyAlert({
    required this.reason,
    required this.title,
    required this.message,
    required this.triggeredAt,
  });
}

class MomentSpot {
  final String id;
  final String place;
  final String caption;
  final String photoPath;
  final String songTitle;
  final String dateLabel;
  final double lat;
  final double lng;

  const MomentSpot({
    required this.id,
    required this.place,
    required this.caption,
    required this.photoPath,
    required this.songTitle,
    required this.dateLabel,
    required this.lat,
    required this.lng,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'place': place,
        'caption': caption,
        'photoPath': photoPath,
        'songTitle': songTitle,
        'dateLabel': dateLabel,
        'lat': lat,
        'lng': lng,
      };

  factory MomentSpot.fromJson(Map<String, dynamic> m) => MomentSpot(
        id: m['id'] as String? ?? '',
        place: m['place'] as String? ?? 'Spot Baru',
        caption: m['caption'] as String? ?? '',
        photoPath: m['photoPath'] as String? ?? '',
        songTitle: m['songTitle'] as String? ?? '',
        dateLabel: m['dateLabel'] as String? ?? 'Hari ini',
        lat: (m['lat'] as num? ?? -6.2088).toDouble(),
        lng: (m['lng'] as num? ?? 106.8456).toDouble(),
      );
}

class VehiclePart {
  final String id;
  final String name;
  final int intervalKm;
  final int lastServiceKm;

  const VehiclePart({
    required this.id,
    required this.name,
    required this.intervalKm,
    required this.lastServiceKm,
  });

  double healthPercent(int currentOdometer) {
    final used = (currentOdometer - lastServiceKm).clamp(0, intervalKm);
    return (1.0 - (used / intervalKm)).clamp(0.0, 1.0);
  }

  int remainingKm(int currentOdometer) =>
      (lastServiceKm + intervalKm) - currentOdometer;

  VehiclePart copyWith({int? lastServiceKm}) => VehiclePart(
        id: id,
        name: name,
        intervalKm: intervalKm,
        lastServiceKm: lastServiceKm ?? this.lastServiceKm,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'intervalKm': intervalKm,
        'lastServiceKm': lastServiceKm,
      };

  factory VehiclePart.fromJson(Map<String, dynamic> m) => VehiclePart(
        id: m['id'] as String? ?? '',
        name: m['name'] as String? ?? '',
        intervalKm: m['intervalKm'] as int? ?? 2500,
        lastServiceKm: m['lastServiceKm'] as int? ?? 0,
      );
}

class RideVehicle {
  final String id;
  final String name;
  final String type;
  final String plate;
  final int odometerKm;
  final List<VehiclePart> parts;

  const RideVehicle({
    required this.id,
    required this.name,
    required this.type,
    required this.plate,
    required this.odometerKm,
    required this.parts,
  });

  RideVehicle copyWith({
    int? odometerKm,
    List<VehiclePart>? parts,
  }) =>
      RideVehicle(
        id: id,
        name: name,
        type: type,
        plate: plate,
        odometerKm: odometerKm ?? this.odometerKm,
        parts: parts ?? this.parts,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'plate': plate,
        'odometerKm': odometerKm,
        'parts': parts.map((e) => e.toJson()).toList(),
      };

  factory RideVehicle.fromJson(Map<String, dynamic> m) => RideVehicle(
        id: m['id'] as String? ?? 'v1',
        name: m['name'] as String? ?? 'Kendaraan',
        type: m['type'] as String? ?? 'Motor',
        plate: m['plate'] as String? ?? '',
        odometerKm: m['odometerKm'] as int? ?? 0,
        parts: ((m['parts'] as List?) ?? const [])
            .map((e) => VehiclePart.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class MapRideCheckState {
  final LatLng userPosition;
  final bool hasRealGpsFix;
  final double currentSpeedKmh;
  final double headingDeg;
  final MapDestination? destination;
  final String routeProfile;
  final List<LatLng> routePoints;
  final List<NavStep> navSteps;
  final int currentStepIndex;
  final double routeDistanceKm;
  final int routeEtaMinutes;
  final String nextTurnInstruction;
  final bool navigating;
  final bool loadingRoute;
  final List<MapDestination> searchResults;
  final List<MapDestination> nearbyPois;
  final bool searchingPlaces;
  final String activeFilter;

  final bool recording;
  final double recordedKm;
  final int recordedSeconds;
  final double topSpeedKmh;
  final List<LatLng> recordedPath;
  final RideCheckSafetyAlert? activeSafetyAlert;

  final List<RideVehicle> vehicles;
  final String activeVehicleId;
  final bool showWorkshops;
  final List<MomentSpot> spots;
  final String stickerStyle;

  const MapRideCheckState({
    this.userPosition = const LatLng(-6.2088, 106.8456),
    this.hasRealGpsFix = false,
    this.currentSpeedKmh = 0.0,
    this.headingDeg = 0.0,
    this.destination,
    this.routeProfile = 'driving',
    this.routePoints = const [],
    this.navSteps = const [],
    this.currentStepIndex = 0,
    this.routeDistanceKm = 0.0,
    this.routeEtaMinutes = 0,
    this.nextTurnInstruction = '',
    this.navigating = false,
    this.loadingRoute = false,
    this.searchResults = const [],
    this.nearbyPois = const [],
    this.searchingPlaces = false,
    this.activeFilter = 'terdekat',
    this.recording = false,
    this.recordedKm = 0.0,
    this.recordedSeconds = 0,
    this.topSpeedKmh = 0.0,
    this.recordedPath = const [],
    this.activeSafetyAlert,
    this.vehicles = const [],
    this.activeVehicleId = '',
    this.showWorkshops = false,
    this.spots = const [],
    this.stickerStyle = 'minimal',
  });

  RideVehicle? get activeVehicle {
    if (vehicles.isEmpty) return null;
    for (final v in vehicles) {
      if (v.id == activeVehicleId) return v;
    }
    return vehicles.first;
  }

  MapRideCheckState copyWith({
    LatLng? userPosition,
    bool? hasRealGpsFix,
    double? currentSpeedKmh,
    double? headingDeg,
    MapDestination? destination,
    bool clearDestination = false,
    String? routeProfile,
    List<LatLng>? routePoints,
    List<NavStep>? navSteps,
    int? currentStepIndex,
    double? routeDistanceKm,
    int? routeEtaMinutes,
    String? nextTurnInstruction,
    bool? navigating,
    bool? loadingRoute,
    List<MapDestination>? searchResults,
    List<MapDestination>? nearbyPois,
    bool? searchingPlaces,
    String? activeFilter,
    bool? recording,
    double? recordedKm,
    int? recordedSeconds,
    double? topSpeedKmh,
    List<LatLng>? recordedPath,
    RideCheckSafetyAlert? activeSafetyAlert,
    bool clearSafetyAlert = false,
    List<RideVehicle>? vehicles,
    String? activeVehicleId,
    bool? showWorkshops,
    List<MomentSpot>? spots,
    String? stickerStyle,
  }) {
    return MapRideCheckState(
      userPosition: userPosition ?? this.userPosition,
      hasRealGpsFix: hasRealGpsFix ?? this.hasRealGpsFix,
      currentSpeedKmh: currentSpeedKmh ?? this.currentSpeedKmh,
      headingDeg: headingDeg ?? this.headingDeg,
      destination: clearDestination ? null : (destination ?? this.destination),
      routeProfile: routeProfile ?? this.routeProfile,
      routePoints: routePoints ?? this.routePoints,
      navSteps: navSteps ?? this.navSteps,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      routeDistanceKm: routeDistanceKm ?? this.routeDistanceKm,
      routeEtaMinutes: routeEtaMinutes ?? this.routeEtaMinutes,
      nextTurnInstruction: nextTurnInstruction ?? this.nextTurnInstruction,
      navigating: navigating ?? this.navigating,
      loadingRoute: loadingRoute ?? this.loadingRoute,
      searchResults: searchResults ?? this.searchResults,
      nearbyPois: nearbyPois ?? this.nearbyPois,
      searchingPlaces: searchingPlaces ?? this.searchingPlaces,
      activeFilter: activeFilter ?? this.activeFilter,
      recording: recording ?? this.recording,
      recordedKm: recordedKm ?? this.recordedKm,
      recordedSeconds: recordedSeconds ?? this.recordedSeconds,
      topSpeedKmh: topSpeedKmh ?? this.topSpeedKmh,
      recordedPath: recordedPath ?? this.recordedPath,
      activeSafetyAlert: clearSafetyAlert
          ? null
          : (activeSafetyAlert ?? this.activeSafetyAlert),
      vehicles: vehicles ?? this.vehicles,
      activeVehicleId: activeVehicleId ?? this.activeVehicleId,
      showWorkshops: showWorkshops ?? this.showWorkshops,
      spots: spots ?? this.spots,
      stickerStyle: stickerStyle ?? this.stickerStyle,
    );
  }
}

List<VehiclePart> defaultPartsForType(String type, int currentOdometer) {
  if (type == 'Mobil') {
    return [
      VehiclePart(
        id: 'oli_mobil',
        name: 'Oli Mesin',
        intervalKm: 10000,
        lastServiceKm: currentOdometer,
      ),
      VehiclePart(
        id: 'ban_mobil',
        name: 'Spooring & Ban',
        intervalKm: 15000,
        lastServiceKm: currentOdometer,
      ),
      VehiclePart(
        id: 'ac_mobil',
        name: 'Filter Kabin AC',
        intervalKm: 12000,
        lastServiceKm: currentOdometer,
      ),
      VehiclePart(
        id: 'rem_mobil',
        name: 'Kampas Rem',
        intervalKm: 20000,
        lastServiceKm: currentOdometer,
      ),
    ];
  }
  return [
    VehiclePart(
      id: 'oli_motor',
      name: 'Oli Mesin',
      intervalKm: 2500,
      lastServiceKm: currentOdometer,
    ),
    VehiclePart(
      id: 'rem_motor',
      name: 'Kampas Rem',
      intervalKm: 8000,
      lastServiceKm: currentOdometer,
    ),
    VehiclePart(
      id: 'vbelt_motor',
      name: 'V-Belt / Rantai',
      intervalKm: 15000,
      lastServiceKm: currentOdometer,
    ),
    VehiclePart(
      id: 'filter_motor',
      name: 'Filter Udara',
      intervalKm: 10000,
      lastServiceKm: currentOdometer,
    ),
  ];
}

class MapRideCheckNotifier extends StateNotifier<MapRideCheckState> {
  final String _userId;
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      headers: {'User-Agent': 'SonaraApp/1.3.0 (contact: sonara.app)'},
    ),
  );
  final FlutterTts _tts = FlutterTts();
  final Distance _haversine = const Distance();

  StreamSubscription<Position>? _gpsSub;
  Timer? _clockTimer;
  Timer? _searchDebounce;
  String _activeVoiceMode = 'on';
  DateTime? _stoppedSince;
  double _prevSpeedKmh = 0.0;
  DateTime _lastRerouteAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _lastSpokenStep = -1;

  MapRideCheckNotifier(this._userId) : super(const MapRideCheckState()) {
    _initTts();
    unawaited(_loadLocal());
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.52);
    } catch (_) {}
  }

  Future<void> _loadLocal() async {
    final raw = await SonaraVault.readUserJson(_userId, 'map_ridecheck.json');
    if (raw is! Map<String, dynamic> || !mounted) return;
    final spots = ((raw['spots'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(MomentSpot.fromJson)
        .toList();
    final vehicles = ((raw['vehicles'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RideVehicle.fromJson)
        .toList();
    final savedActiveId = raw['activeVehicleId'] as String? ?? '';
    state = state.copyWith(
      spots: spots,
      vehicles: vehicles,
      activeVehicleId: savedActiveId.isNotEmpty
          ? savedActiveId
          : (vehicles.isNotEmpty ? vehicles.first.id : ''),
    );
  }

  Future<void> _saveLocal() async {
    await SonaraVault.writeUserJson(_userId, 'map_ridecheck.json', {
      'spots': state.spots.map((e) => e.toJson()).toList(),
      'vehicles': state.vehicles.map((e) => e.toJson()).toList(),
      'activeVehicleId': state.activeVehicleId,
    });
  }

  Future<void> addVehicle({
    required String name,
    required String type,
    String plate = '',
    int odometerKm = 0,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;
    final safeOdo = odometerKm < 0 ? 0 : odometerKm;
    final vehicle = RideVehicle(
      id: 'veh_${DateTime.now().millisecondsSinceEpoch}',
      name: cleanName,
      type: type == 'Mobil' ? 'Mobil' : 'Motor',
      plate: plate.trim().toUpperCase(),
      odometerKm: safeOdo,
      parts: defaultPartsForType(type, safeOdo),
    );
    final nextList = [...state.vehicles, vehicle];
    state = state.copyWith(
      vehicles: nextList,
      activeVehicleId: vehicle.id,
    );
    await _saveLocal();
  }

  Future<void> removeVehicle(String id) async {
    final nextList = state.vehicles.where((v) => v.id != id).toList();
    final nextActive = nextList.any((v) => v.id == state.activeVehicleId)
        ? state.activeVehicleId
        : (nextList.isNotEmpty ? nextList.first.id : '');
    state = state.copyWith(
      vehicles: nextList,
      activeVehicleId: nextActive,
    );
    await _saveLocal();
  }

  void setActiveFilter(String filter) {
    state = state.copyWith(
      activeFilter: filter,
      showWorkshops: filter == 'bengkel',
    );
  }

  void setRouteProfile(String profile) {
    final normalized = profile == 'foot' ? 'foot' : 'driving';
    if (state.routeProfile == normalized) return;
    state = state.copyWith(routeProfile: normalized);
    if (state.destination != null) {
      unawaited(selectDestination(state.destination!));
    }
  }

  Future<void> speakGuidance(String text, String voiceMode) async {
    if (voiceMode == 'off' || text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<String?> locateMe() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return 'GPS belum aktif. Nyalakan Lokasi perangkat terlebih dahulu.';
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) {
        return 'Izin lokasi ditolak. Aktifkan izin lokasi untuk Sonara.';
      }
      if (perm == LocationPermission.deniedForever) {
        return 'Izin lokasi diblokir. Buka Pengaturan aplikasi untuk mengizinkan.';
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (mounted) {
        state = state.copyWith(
          userPosition: LatLng(pos.latitude, pos.longitude),
          hasRealGpsFix: true,
          currentSpeedKmh: pos.speed > 0 ? pos.speed * 3.6 : 0.0,
          headingDeg: pos.heading >= 0 ? pos.heading : 0.0,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  void searchPlacesDebounced(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      unawaited(searchPlaces(query));
    });
  }

  Future<void> searchPlaces(String query, {bool asNearbyPois = false}) async {
    final q = query.trim();
    if (q.isEmpty) {
      state = state.copyWith(
        searchResults: const [],
        nearbyPois: asNearbyPois ? const [] : state.nearbyPois,
        searchingPlaces: false,
      );
      return;
    }
    state = state.copyWith(searchingPlaces: true);
    try {
      final pos = state.userPosition;
      const dLat = 0.08;
      const dLng = 0.08;
      final viewbox =
          '${pos.longitude - dLng},${pos.latitude + dLat},${pos.longitude + dLng},${pos.latitude - dLat}';

      final res = await _dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': q,
          'format': 'json',
          'limit': asNearbyPois ? 12 : 6,
          'viewbox': viewbox,
          'bounded': asNearbyPois ? 1 : 0,
        },
      );
      final list = (res.data as List?) ?? const [];
      final found = list.map((item) {
        final m = item as Map<String, dynamic>;
        final display = (m['display_name'] as String?) ?? q;
        final parts = display.split(',');
        return MapDestination(
          id: 'nom_${m['place_id']}',
          name: parts.first.trim(),
          subtitle: parts.skip(1).take(2).join(', ').trim(),
          lat: double.tryParse('${m['lat']}') ?? pos.latitude,
          lng: double.tryParse('${m['lon']}') ?? pos.longitude,
          category: q.toLowerCase(),
        );
      }).toList();
      if (mounted) {
        state = state.copyWith(
          searchResults: asNearbyPois ? const [] : found,
          nearbyPois: asNearbyPois ? found : state.nearbyPois,
          searchingPlaces: false,
        );
      }
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          searchResults: const [],
          searchingPlaces: false,
        );
      }
    }
  }

  String _formatIndoManeuver(Map<String, dynamic> step) {
    final maneuver = (step['maneuver'] as Map?) ?? const {};
    final type = (maneuver['type'] as String? ?? '').toLowerCase();
    final mod = (maneuver['modifier'] as String? ?? '').toLowerCase();
    final road = (step['name'] as String? ?? '').trim();
    final distM = ((step['distance'] as num?) ?? 0).round();
    final distLabel = distM >= 1000
        ? '${(distM / 1000.0).toStringAsFixed(1)} km'
        : '$distM m';
    final roadPart = road.isNotEmpty ? ' ke $road' : '';

    if (type == 'arrive') return 'Tiba di tujuan';
    if (type == 'depart') {
      return road.isNotEmpty
          ? 'Mulai perjalanan di $road sejauh $distLabel'
          : 'Mulai perjalanan sejauh $distLabel';
    }
    if (type == 'roundabout' || type == 'rotary') {
      return 'Masuk bundaran$roadPart dalam $distLabel';
    }
    if (mod.contains('uturn')) return 'Putar balik$roadPart dalam $distLabel';
    if (mod.contains('left')) return 'Belok kiri$roadPart dalam $distLabel';
    if (mod.contains('right')) return 'Belok kanan$roadPart dalam $distLabel';
    return 'Lurus terus$roadPart sejauh $distLabel';
  }

  Future<void> selectDestination(MapDestination dest) async {
    state = state.copyWith(
      destination: dest,
      searchResults: const [],
      loadingRoute: true,
    );
    final orig = state.userPosition;
    final profile = state.routeProfile == 'foot' ? 'foot' : 'driving';
    try {
      final url =
          'https://router.project-osrm.org/route/v1/$profile/${orig.longitude},${orig.latitude};${dest.lng},${dest.lat}';
      final res = await _dio.get(
        url,
        queryParameters: {
          'overview': 'full',
          'geometries': 'geojson',
          'steps': 'true',
        },
      );
      final routes = (res.data['routes'] as List?) ?? const [];
      if (routes.isNotEmpty) {
        final r = routes.first as Map<String, dynamic>;
        final coords = (r['geometry']['coordinates'] as List)
            .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
            .toList();
        final km = ((r['distance'] as num? ?? 0) / 1000.0);
        final mins = (((r['duration'] as num? ?? 0) / 60.0).ceil()).clamp(1, 999);

        final parsedSteps = <NavStep>[];
        final legs = (r['legs'] as List?) ?? const [];
        for (final leg in legs.whereType<Map<String, dynamic>>()) {
          final steps = (leg['steps'] as List?) ?? const [];
          for (final s in steps.whereType<Map<String, dynamic>>()) {
            final loc = (s['maneuver']?['location'] as List?) ?? const [];
            final pt = loc.length >= 2
                ? LatLng((loc[1] as num).toDouble(), (loc[0] as num).toDouble())
                : orig;
            parsedSteps.add(NavStep(
              instruction: _formatIndoManeuver(s),
              distanceMeters: ((s['distance'] as num?) ?? 0).toDouble(),
              location: pt,
            ));
          }
        }

        if (mounted) {
          state = state.copyWith(
            routePoints: coords,
            navSteps: parsedSteps,
            currentStepIndex: 0,
            routeDistanceKm: km,
            routeEtaMinutes: mins,
            nextTurnInstruction: parsedSteps.isNotEmpty
                ? parsedSteps.first.instruction
                : 'Ikuti rute menuju ${dest.name}',
            loadingRoute: false,
          );
        }
        return;
      }
    } catch (_) {}

    final distKm = _haversine.as(
      LengthUnit.Kilometer,
      orig,
      LatLng(dest.lat, dest.lng),
    );
    if (mounted) {
      state = state.copyWith(
        routePoints: [orig, LatLng(dest.lat, dest.lng)],
        navSteps: [
          NavStep(
            instruction: 'Arahkan ke ${dest.name}',
            distanceMeters: distKm * 1000,
            location: LatLng(dest.lat, dest.lng),
          ),
        ],
        currentStepIndex: 0,
        routeDistanceKm: distKm,
        routeEtaMinutes:
            (distKm * (profile == 'foot' ? 12.0 : 2.1)).ceil().clamp(1, 999),
        nextTurnInstruction: 'Arahkan ke ${dest.name}',
        loadingRoute: false,
      );
    }
  }

  void clearDestination() {
    state = state.copyWith(
      clearDestination: true,
      routePoints: const [],
      navSteps: const [],
      currentStepIndex: 0,
      routeDistanceKm: 0,
      routeEtaMinutes: 0,
      navigating: false,
    );
    if (!state.recording) _stopGpsStream();
  }

  Future<void> startNavigation(String voiceMode) async {
    final dest = state.destination;
    if (dest == null) return;
    _activeVoiceMode = voiceMode;
    _lastSpokenStep = -1;
    state = state.copyWith(navigating: true);
    _ensureGpsStream();
    final veh = state.activeVehicle;
    final vehiclePrefix = veh != null ? 'Dengan ${veh.name}, ' : '';
    final firstHint = state.navSteps.isNotEmpty
        ? ' ${state.navSteps.first.instruction}.'
        : '';
    await speakGuidance(
      '${vehiclePrefix}navigasi dimulai menuju ${dest.name}. Perkiraan waktu tempuh ${state.routeEtaMinutes} menit.$firstHint',
      voiceMode,
    );
  }

  Future<void> stopNavigation() async {
    state = state.copyWith(navigating: false);
    if (!state.recording) _stopGpsStream();
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void _ensureGpsStream() {
    if (_gpsSub != null) return;
    try {
      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 4,
        ),
      ).listen(_onGpsUpdate, onError: (_) {});
    } catch (_) {}
  }

  void _stopGpsStream() {
    _gpsSub?.cancel();
    _gpsSub = null;
    _stoppedSince = null;
  }

  double _minDistanceToRouteMeters(LatLng pt) {
    if (state.routePoints.isEmpty) return 0.0;
    double best = double.infinity;
    for (final rp in state.routePoints) {
      final d = _haversine.as(LengthUnit.Meter, pt, rp);
      if (d < best) best = d;
    }
    return best;
  }

  void _onGpsUpdate(Position pos) {
    if (!mounted) return;
    final pt = LatLng(pos.latitude, pos.longitude);
    final speedKmh = pos.speed > 0 ? pos.speed * 3.6 : 0.0;
    final heading = pos.heading >= 0 ? pos.heading : state.headingDeg;

    double nextRecordedKm = state.recordedKm;
    double nextTopSpeed = state.topSpeedKmh;
    List<LatLng> nextPath = state.recordedPath;

    if (state.recording && pos.accuracy <= 35.0) {
      if (nextPath.isNotEmpty) {
        final stepM = _haversine.as(LengthUnit.Meter, nextPath.last, pt);
        if (stepM >= 4.0 && stepM < 500.0) {
          nextRecordedKm += stepM / 1000.0;
          nextPath = [...nextPath, pt];
        }
      } else {
        nextPath = [pt];
      }
      if (speedKmh > nextTopSpeed && speedKmh < 240.0) {
        nextTopSpeed = speedKmh;
      }
    }

    if ((state.recording || state.navigating) && state.activeSafetyAlert == null) {
      if (_prevSpeedKmh >= 35.0 && speedKmh <= 2.0) {
        _triggerSafetyAlert(
          reason: 'hard_brake',
          title: 'Pengereman Ekstrem Terdeteksi',
          message:
              'RideCheck mendeteksi penurunan kecepatan mendadak. Apakah kamu baik-baik saja?',
        );
      } else if (speedKmh < 1.5 && state.recordedKm > 0.15) {
        _stoppedSince ??= DateTime.now();
        if (DateTime.now().difference(_stoppedSince!).inSeconds >= 120) {
          _triggerSafetyAlert(
            reason: 'long_stop',
            title: 'Perhentian Lama Tak Terduga',
            message:
                'RideCheck mendeteksi kamu berhenti lebih dari 2 menit sebelum tiba. Apakah kamu baik-baik saja?',
          );
        }
      } else {
        _stoppedSince = null;
      }
    }
    _prevSpeedKmh = speedKmh;

    int stepIdx = state.currentStepIndex;
    String nextInstr = state.nextTurnInstruction;
    double remKm = state.routeDistanceKm;
    int remEta = state.routeEtaMinutes;

    if (state.navigating && state.destination != null) {
      final destPt = LatLng(state.destination!.lat, state.destination!.lng);
      final distToDestM = _haversine.as(LengthUnit.Meter, pt, destPt);
      remKm = distToDestM / 1000.0;
      remEta =
          (remKm * (state.routeProfile == 'foot' ? 12.0 : 2.1)).ceil().clamp(1, 999);

      if (distToDestM <= 25.0) {
        nextInstr = 'Tiba di ${state.destination!.name}';
        unawaited(speakGuidance(
            'Kamu telah tiba di ${state.destination!.name}.', _activeVoiceMode));
      } else if (state.navSteps.isNotEmpty) {
        while (stepIdx < state.navSteps.length - 1) {
          final stepDist = _haversine.as(
            LengthUnit.Meter,
            pt,
            state.navSteps[stepIdx].location,
          );
          if (stepDist < 28.0) {
            stepIdx++;
          } else {
            break;
          }
        }
        nextInstr = state.navSteps[stepIdx].instruction;
        final toManeuver = _haversine.as(
          LengthUnit.Meter,
          pt,
          state.navSteps[stepIdx].location,
        );
        if (toManeuver <= 150.0 && _lastSpokenStep != stepIdx) {
          _lastSpokenStep = stepIdx;
          unawaited(speakGuidance(nextInstr, _activeVoiceMode));
        }
      }

      final offRouteM = _minDistanceToRouteMeters(pt);
      if (offRouteM > 150.0 && state.activeSafetyAlert == null) {
        _triggerSafetyAlert(
          reason: 'off_route',
          title: 'Melenceng Jauh dari Rute',
          message:
              'RideCheck mendeteksi kamu menyimpang lebih dari 150 meter dari rute aktif. Apakah kamu baik-baik saja?',
        );
      } else if (offRouteM > 65.0 &&
          DateTime.now().difference(_lastRerouteAt).inSeconds >= 12) {
        _lastRerouteAt = DateTime.now();
        unawaited(speakGuidance('Menghitung ulang rute.', _activeVoiceMode));
        unawaited(selectDestination(state.destination!));
      }
    }

    state = state.copyWith(
      userPosition: pt,
      hasRealGpsFix: true,
      currentSpeedKmh: speedKmh,
      headingDeg: heading,
      recordedKm: nextRecordedKm,
      topSpeedKmh: nextTopSpeed,
      recordedPath: nextPath,
      currentStepIndex: stepIdx,
      nextTurnInstruction: nextInstr,
      routeDistanceKm: remKm,
      routeEtaMinutes: remEta,
    );
  }

  void _triggerSafetyAlert({
    required String reason,
    required String title,
    required String message,
  }) {
    state = state.copyWith(
      activeSafetyAlert: RideCheckSafetyAlert(
        reason: reason,
        title: title,
        message: message,
        triggeredAt: DateTime.now(),
      ),
    );
    unawaited(speakGuidance(
      'RideCheck mendeteksi perhentian tak terduga. Apakah kamu baik-baik saja?',
      _activeVoiceMode == 'off' ? 'alerts' : _activeVoiceMode,
    ));
  }

  void triggerTestSafetyCheck() {
    _triggerSafetyAlert(
      reason: 'test',
      title: 'Uji Cek Keselamatan RideCheck',
      message:
          'RideCheck mendeteksi perhentian tak terduga. Apakah kamu baik-baik saja?',
    );
  }

  void dismissSafetyAlert() {
    _stoppedSince = null;
    state = state.copyWith(clearSafetyAlert: true);
  }

  void toggleRideRecording() {
    if (!state.recording) {
      state = state.copyWith(
        recording: true,
        recordedKm: 0.0,
        recordedSeconds: 0,
        topSpeedKmh: 0.0,
        recordedPath: state.hasRealGpsFix ? [state.userPosition] : const [],
        clearSafetyAlert: true,
      );
      _ensureGpsStream();
      _clockTimer?.cancel();
      _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !state.recording) return;
        state = state.copyWith(recordedSeconds: state.recordedSeconds + 1);
      });
    } else {
      _clockTimer?.cancel();
      if (!state.navigating) _stopGpsStream();
      final active = state.activeVehicle;
      if (active != null && state.recordedKm >= 0.5) {
        final addKm = state.recordedKm.round().clamp(1, 2000);
        final updatedVehicles = state.vehicles.map((v) {
          if (v.id == active.id) {
            return v.copyWith(odometerKm: v.odometerKm + addKm);
          }
          return v;
        }).toList();
        state = state.copyWith(recording: false, vehicles: updatedVehicles);
        unawaited(_saveLocal());
      } else {
        state = state.copyWith(recording: false);
      }
    }
  }

  void selectVehicle(String id) {
    state = state.copyWith(activeVehicleId: id);
    unawaited(_saveLocal());
  }

  void logServicePart(String partId) {
    final active = state.activeVehicle;
    if (active == null) return;
    final updated = state.vehicles.map((v) {
      if (v.id != active.id) return v;
      final nextParts = v.parts
          .map((p) => p.id == partId ? p.copyWith(lastServiceKm: v.odometerKm) : p)
          .toList();
      return v.copyWith(parts: nextParts);
    }).toList();
    state = state.copyWith(vehicles: updated);
    unawaited(_saveLocal());
  }

  void toggleWorkshops() {
    final next = !state.showWorkshops;
    state = state.copyWith(showWorkshops: next);
    if (next) {
      unawaited(searchPlaces('Bengkel', asNearbyPois: true));
    } else {
      state = state.copyWith(nearbyPois: const []);
    }
  }

  void setStickerStyle(String style) {
    state = state.copyWith(stickerStyle: style);
  }

  Future<void> addMomentSpot({
    required String place,
    required String caption,
    required String photoPath,
    required String songTitle,
  }) async {
    final targetLat = state.destination?.lat ?? state.userPosition.latitude;
    final targetLng = state.destination?.lng ?? state.userPosition.longitude;
    final spot = MomentSpot(
      id: 'spot_${DateTime.now().millisecondsSinceEpoch}',
      place: place.trim().isEmpty ? 'Spot Baru' : place.trim(),
      caption: caption.trim().isEmpty ? 'Momen perjalanan' : caption.trim(),
      photoPath: photoPath,
      songTitle: songTitle,
      dateLabel: 'Hari ini',
      lat: targetLat,
      lng: targetLng,
    );
    state = state.copyWith(spots: [spot, ...state.spots]);
    await _saveLocal();
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _clockTimer?.cancel();
    _searchDebounce?.cancel();
    super.dispose();
  }
}

final mapRideCheckProvider =
    StateNotifierProvider<MapRideCheckNotifier, MapRideCheckState>((ref) {
  final userId = ref.watch(authProvider.select((a) => a.session.userId));
  return MapRideCheckNotifier(userId);
});
