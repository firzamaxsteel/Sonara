import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MapDestination {
  final String id;
  final String name;
  final String subtitle;
  final double lat;
  final double lng;

  const MapDestination({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.lat,
    required this.lng,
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
        lat: (m['lat'] as num? ?? -3.3194).toDouble(),
        lng: (m['lng'] as num? ?? 114.5908).toDouble(),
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
  final String type; // 'Motor' | 'Mobil'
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

class PartnerWorkshop {
  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;

  const PartnerWorkshop({
    required this.id,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });
}

class MapRideCheckState {
  final LatLng userPosition;
  final MapDestination? destination;
  final List<LatLng> routePoints;
  final double routeDistanceKm;
  final int routeEtaMinutes;
  final String nextTurnInstruction;
  final bool navigating;
  final bool loadingRoute;
  final List<MapDestination> searchResults;
  final bool searchingPlaces;
  final String activeFilter; // 'terdekat' | 'kafe' | 'bengkel' | 'spot'

  // RideCheck live recording
  final bool recording;
  final double recordedKm;
  final int recordedSeconds;
  final double topSpeedKmh;
  final List<LatLng> recordedPath;

  // Garage (starts empty — user adds their own vehicles), Workshops & Foto Spot
  final List<RideVehicle> vehicles;
  final String activeVehicleId;
  final bool showWorkshops;
  final List<MomentSpot> spots;
  final String stickerStyle; // 'minimal' | 'neon' | 'kartu'

  const MapRideCheckState({
    this.userPosition = const LatLng(-3.3194, 114.5908),
    this.destination,
    this.routePoints = const [],
    this.routeDistanceKm = 0.0,
    this.routeEtaMinutes = 0,
    this.nextTurnInstruction = '',
    this.navigating = false,
    this.loadingRoute = false,
    this.searchResults = const [],
    this.searchingPlaces = false,
    this.activeFilter = 'terdekat',
    this.recording = false,
    this.recordedKm = 0.0,
    this.recordedSeconds = 0,
    this.topSpeedKmh = 0.0,
    this.recordedPath = const [],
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
    MapDestination? destination,
    bool clearDestination = false,
    List<LatLng>? routePoints,
    double? routeDistanceKm,
    int? routeEtaMinutes,
    String? nextTurnInstruction,
    bool? navigating,
    bool? loadingRoute,
    List<MapDestination>? searchResults,
    bool? searchingPlaces,
    String? activeFilter,
    bool? recording,
    double? recordedKm,
    int? recordedSeconds,
    double? topSpeedKmh,
    List<LatLng>? recordedPath,
    List<RideVehicle>? vehicles,
    String? activeVehicleId,
    bool? showWorkshops,
    List<MomentSpot>? spots,
    String? stickerStyle,
  }) {
    return MapRideCheckState(
      userPosition: userPosition ?? this.userPosition,
      destination: clearDestination ? null : (destination ?? this.destination),
      routePoints: routePoints ?? this.routePoints,
      routeDistanceKm: routeDistanceKm ?? this.routeDistanceKm,
      routeEtaMinutes: routeEtaMinutes ?? this.routeEtaMinutes,
      nextTurnInstruction: nextTurnInstruction ?? this.nextTurnInstruction,
      navigating: navigating ?? this.navigating,
      loadingRoute: loadingRoute ?? this.loadingRoute,
      searchResults: searchResults ?? this.searchResults,
      searchingPlaces: searchingPlaces ?? this.searchingPlaces,
      activeFilter: activeFilter ?? this.activeFilter,
      recording: recording ?? this.recording,
      recordedKm: recordedKm ?? this.recordedKm,
      recordedSeconds: recordedSeconds ?? this.recordedSeconds,
      topSpeedKmh: topSpeedKmh ?? this.topSpeedKmh,
      recordedPath: recordedPath ?? this.recordedPath,
      vehicles: vehicles ?? this.vehicles,
      activeVehicleId: activeVehicleId ?? this.activeVehicleId,
      showWorkshops: showWorkshops ?? this.showWorkshops,
      spots: spots ?? this.spots,
      stickerStyle: stickerStyle ?? this.stickerStyle,
    );
  }
}

const List<MapDestination> quickMapPlaces = [
  MapDestination(
    id: 'bromo',
    name: 'Gunung Bromo',
    subtitle: 'Jawa Timur, Indonesia',
    lat: -7.9425,
    lng: 112.9530,
  ),
  MapDestination(
    id: 'barito',
    name: 'Jembatan Barito',
    subtitle: 'Kalimantan Selatan',
    lat: -3.2185,
    lng: 114.5612,
  ),
  MapDestination(
    id: 'siring',
    name: 'Siring Menara Pandang',
    subtitle: 'Banjarmasin, Kalsel',
    lat: -3.3186,
    lng: 114.5944,
  ),
  MapDestination(
    id: 'kuta',
    name: 'Pantai Kuta',
    subtitle: 'Badung, Bali',
    lat: -8.7185,
    lng: 115.1686,
  ),
];

const List<PartnerWorkshop> partnerWorkshops = [
  PartnerWorkshop(
    id: 'w1',
    name: 'Bengkel Mitra Sonara A. Yani',
    address: 'Jl. A. Yani Km 4.5, Banjarmasin',
    lat: -3.3340,
    lng: 114.6140,
  ),
  PartnerWorkshop(
    id: 'w2',
    name: 'RideCheck Pitstop Kayutangi',
    address: 'Jl. Brigjen H. Hasan Basri, Banjarmasin',
    lat: -3.2932,
    lng: 114.5880,
  ),
];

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
  static const _spotsKey = 'sonara_map_spots_v1';
  static const _vehiclesKey = 'sonara_ride_vehicles_v2';
  static const _activeVehicleKey = 'sonara_active_vehicle_v2';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      headers: {'User-Agent': 'SonaraApp/1.2.6'},
    ),
  );
  final FlutterTts _tts = FlutterTts();
  Timer? _rideTimer;

  MapRideCheckNotifier() : super(const MapRideCheckState()) {
    _initTts();
    _loadLocal();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.52);
    } catch (_) {}
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final spotsRaw = prefs.getString(_spotsKey);
    final vehRaw = prefs.getString(_vehiclesKey);
    final savedActiveId = prefs.getString(_activeVehicleKey) ?? '';

    List<MomentSpot> spots = const [];
    List<RideVehicle> vehicles = const [];

    if (spotsRaw != null && spotsRaw.isNotEmpty) {
      try {
        spots = (jsonDecode(spotsRaw) as List)
            .map((e) => MomentSpot.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    if (vehRaw != null && vehRaw.isNotEmpty) {
      try {
        vehicles = (jsonDecode(vehRaw) as List)
            .map((e) => RideVehicle.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    if (mounted) {
      state = state.copyWith(
        spots: spots,
        vehicles: vehicles,
        activeVehicleId: savedActiveId.isNotEmpty
            ? savedActiveId
            : (vehicles.isNotEmpty ? vehicles.first.id : ''),
      );
    }
  }

  Future<void> _saveSpots() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _spotsKey,
      jsonEncode(state.spots.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _saveVehicles() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _vehiclesKey,
      jsonEncode(state.vehicles.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(_activeVehicleKey, state.activeVehicleId);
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
    await _saveVehicles();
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
    await _saveVehicles();
  }

  void setActiveFilter(String filter) {
    state = state.copyWith(
      activeFilter: filter,
      showWorkshops: filter == 'bengkel' ? true : state.showWorkshops,
    );
  }

  Future<void> speakGuidance(String text, String voiceMode) async {
    if (voiceMode == 'off') return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<String?> locateMe() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return 'GPS HP belum aktif. Nyalakan Lokasi terlebih dahulu.';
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
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> searchPlaces(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      state = state.copyWith(searchResults: const [], searchingPlaces: false);
      return;
    }
    state = state.copyWith(searchingPlaces: true);
    try {
      final res = await _dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {'q': q, 'format': 'json', 'limit': 5},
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
          lat: double.tryParse('${m['lat']}') ?? -3.3194,
          lng: double.tryParse('${m['lon']}') ?? 114.5908,
        );
      }).toList();
      if (mounted) {
        state = state.copyWith(searchResults: found, searchingPlaces: false);
      }
    } catch (_) {
      final fallback = quickMapPlaces
          .where((p) => p.name.toLowerCase().contains(q.toLowerCase()))
          .toList();
      if (mounted) {
        state = state.copyWith(searchResults: fallback, searchingPlaces: false);
      }
    }
  }

  Future<void> selectDestination(MapDestination dest) async {
    state = state.copyWith(
      destination: dest,
      searchResults: const [],
      loadingRoute: true,
    );
    final orig = state.userPosition;
    try {
      final url =
          'https://router.project-osrm.org/route/v1/driving/${orig.longitude},${orig.latitude};${dest.lng},${dest.lat}';
      final res = await _dio.get(
        url,
        queryParameters: {'overview': 'full', 'geometries': 'geojson'},
      );
      final routes = (res.data['routes'] as List?) ?? const [];
      if (routes.isNotEmpty) {
        final r = routes.first as Map<String, dynamic>;
        final coords = (r['geometry']['coordinates'] as List)
            .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
            .toList();
        final km = ((r['distance'] as num? ?? 0) / 1000.0);
        final mins = (((r['duration'] as num? ?? 0) / 60.0).ceil()).clamp(1, 999);
        if (mounted) {
          state = state.copyWith(
            routePoints: coords,
            routeDistanceKm: km,
            routeEtaMinutes: mins,
            nextTurnInstruction: 'Ikuti rute menuju ${dest.name}',
            loadingRoute: false,
          );
        }
        return;
      }
    } catch (_) {}

    final distKm = const Distance().as(
      LengthUnit.Kilometer,
      orig,
      LatLng(dest.lat, dest.lng),
    );
    if (mounted) {
      state = state.copyWith(
        routePoints: [orig, LatLng(dest.lat, dest.lng)],
        routeDistanceKm: distKm,
        routeEtaMinutes: (distKm * 2.1).ceil().clamp(2, 999),
        nextTurnInstruction: 'Arahkan ke ${dest.name}',
        loadingRoute: false,
      );
    }
  }

  void clearDestination() {
    state = state.copyWith(
      clearDestination: true,
      routePoints: const [],
      routeDistanceKm: 0,
      routeEtaMinutes: 0,
      navigating: false,
    );
  }

  Future<void> startNavigation(String voiceMode) async {
    final dest = state.destination;
    if (dest == null) return;
    state = state.copyWith(navigating: true);
    final veh = state.activeVehicle;
    final vehiclePrefix = veh != null ? 'Dengan ${veh.name}, ' : '';
    await speakGuidance(
      '${vehiclePrefix}navigasi dimulai menuju ${dest.name}. Perkiraan waktu tempuh ${state.routeEtaMinutes} menit.',
      voiceMode,
    );
  }

  Future<void> stopNavigation() async {
    state = state.copyWith(navigating: false);
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void toggleRideRecording() {
    if (!state.recording) {
      state = state.copyWith(
        recording: true,
        recordedKm: 0.0,
        recordedSeconds: 0,
        topSpeedKmh: 0.0,
        recordedPath: [state.userPosition],
      );
      _rideTimer?.cancel();
      _rideTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !state.recording) return;
        final nextSec = state.recordedSeconds + 1;
        final nextKm = state.recordedKm + 0.014;
        final spd = 42.0 + (nextSec % 17);
        state = state.copyWith(
          recordedSeconds: nextSec,
          recordedKm: nextKm,
          topSpeedKmh: spd > state.topSpeedKmh ? spd : state.topSpeedKmh,
        );
      });
    } else {
      _rideTimer?.cancel();
      final active = state.activeVehicle;
      if (active != null) {
        final addKm = state.recordedKm.round().clamp(1, 500);
        final updatedVehicles = state.vehicles.map((v) {
          if (v.id == active.id) {
            return v.copyWith(odometerKm: v.odometerKm + addKm);
          }
          return v;
        }).toList();
        state = state.copyWith(recording: false, vehicles: updatedVehicles);
        unawaited(_saveVehicles());
      } else {
        state = state.copyWith(recording: false);
      }
    }
  }

  void selectVehicle(String id) {
    state = state.copyWith(activeVehicleId: id);
    unawaited(_saveVehicles());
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
    unawaited(_saveVehicles());
  }

  void toggleWorkshops() {
    state = state.copyWith(showWorkshops: !state.showWorkshops);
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
    await _saveSpots();
  }

  @override
  void dispose() {
    _rideTimer?.cancel();
    super.dispose();
  }
}

final mapRideCheckProvider =
    StateNotifierProvider<MapRideCheckNotifier, MapRideCheckState>(
  (ref) => MapRideCheckNotifier(),
);
