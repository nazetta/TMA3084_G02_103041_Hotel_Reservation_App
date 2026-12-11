import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:free_map/free_map.dart';
import 'package:geolocator/geolocator.dart';

class HotelPin {
  const HotelPin({required this.name, required this.lat, required this.lng});

  final String name;
  final double lat;
  final double lng;
}

class HotelMapPage extends StatefulWidget {
  const HotelMapPage({super.key, this.firestore});

  final FirebaseFirestore? firestore;

  @override
  State<HotelMapPage> createState() => _HotelMapPageState();
}

class _HotelMapPageState extends State<HotelMapPage> {
  static const LatLng _fcsitCenter = LatLng(1.4648, 110.4275);

  static const List<HotelPin> _fallbackHotels = [
    HotelPin(name: 'UNIMAS Inn', lat: 1.4656, lng: 110.4271),
    HotelPin(name: 'Samarahan Suites', lat: 1.4589, lng: 110.4368),
    HotelPin(name: 'Summer Hotel', lat: 1.4622, lng: 110.4455),
  ];

  final MapController _mapController = MapController();

  List<HotelPin> _hotels = _fallbackHotels;
  Position? _userPos;
  HotelPin? _nearestHotel;
  double? _nearestKm;
  String? _locationMessage;
  bool _loadingLocation = false;

  FirebaseFirestore? get _db {
    if (widget.firestore != null) return widget.firestore;
    if (Firebase.apps.isNotEmpty) return FirebaseFirestore.instance;
    return null;
  }

  String get _tileUrl {
    final key = dotenv.isInitialized ? (dotenv.env['MAPTILER_KEY'] ?? '') : '';
    if (key.isEmpty || key == 'PASTE_YOUR_MAPTILER_KEY_HERE') {
      return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    }
    return 'https://api.maptiler.com/maps/openstreetmap/{z}/{x}/{y}.jpg?key=$key';
  }

  @override
  void initState() {
    super.initState();
    _loadHotels();
    _locateUser();
  }

  Future<void> _loadHotels() async {
    final db = _db;
    if (db == null) return;

    try {
      final snap = await db.collection('hotels').get();
      final loaded = <HotelPin>[];

      for (final doc in snap.docs) {
        final data = doc.data();
        final name = (data['name'] as String?) ?? 'Hotel';
        final lat = (data['lat'] as num?)?.toDouble();
        final lng = (data['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          loaded.add(HotelPin(name: name, lat: lat, lng: lng));
        }
      }

      if (loaded.isNotEmpty && mounted) {
        setState(() => _hotels = loaded);
        _updateNearestHotel();
      }
    } catch (_) {
      // Keep fallback UNIMAS hotel coordinates if Firestore read fails.
    }
  }

  Future<void> _locateUser() async {
    setState(() {
      _loadingLocation = true;
      _locationMessage = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationMessage = 'Location services are turned off. Please enable GPS in settings.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _locationMessage = 'Location permission denied. Tap Retry to find the nearest hotel.';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _locationMessage = 'Location permission is permanently denied. Enable it in App Settings.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() => _userPos = pos);
      _updateNearestHotel();
      _mapController.move(LatLng(pos.latitude, pos.longitude), 15);
    } catch (e) {
      if (!mounted) return;
      setState(() => _locationMessage = 'Could not get GPS location: $e');
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  void _updateNearestHotel() {
    final pos = _userPos;
    if (pos == null || _hotels.isEmpty) return;

    HotelPin? closest;
    double minMeters = double.infinity;

    for (final hotel in _hotels) {
      final meters = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        hotel.lat,
        hotel.lng,
      );
      if (meters < minMeters) {
        minMeters = meters;
        closest = hotel;
      }
    }

    setState(() {
      _nearestHotel = closest;
      _nearestKm = minMeters / 1000.0;
    });
  }

  List<Marker> _buildMarkers(ColorScheme colorScheme) {
    final markers = _hotels.map((hotel) {
      final isNearest = _nearestHotel?.name == hotel.name;
      return Marker(
        point: LatLng(hotel.lat, hotel.lng),
        width: 130,
        height: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isNearest ? colorScheme.primary : Colors.white54,
                ),
              ),
              child: Text(
                hotel.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isNearest ? colorScheme.primary : Colors.white,
                ),
              ),
            ),
            Icon(
              Icons.location_on,
              size: 32,
              color: isNearest ? colorScheme.primary : Colors.redAccent,
            ),
          ],
        ),
      );
    }).toList();

    if (_userPos != null) {
      markers.add(
        Marker(
          point: LatLng(_userPos!.latitude, _userPos!.longitude),
          width: 40,
          height: 40,
          child: const Icon(
            Icons.my_location,
            color: Colors.lightBlueAccent,
            size: 30,
          ),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Hotels Map'),
        actions: [
          IconButton(
            tooltip: 'Find my location',
            icon: const Icon(Icons.my_location),
            onPressed: _loadingLocation ? null : _locateUser,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Card(
              color: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: colorScheme.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: _loadingLocation
                    ? const Row(
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Finding your GPS location...'),
                        ],
                      )
                    : _locationMessage != null
                    ? Row(
                        children: [
                          const Icon(
                            Icons.location_off,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _locationMessage!,
                              style: const TextStyle(color: Colors.redAccent),
                            ),
                          ),
                          TextButton(
                            onPressed: _locateUser,
                            child: const Text('Retry'),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Icon(Icons.near_me, color: colorScheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _nearestHotel != null && _nearestKm != null
                                  ? 'Nearest hotel: ${_nearestHotel!.name} (${_nearestKm!.toStringAsFixed(2)} km away)'
                                  : 'Centered on FCSIT UNIMAS',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          Expanded(
            child: FmMap(
              mapController: _mapController,
              mapOptions: MapOptions(
                initialCenter: _fcsitCenter,
                initialZoom: 14,
              ),
              urlTemplate: _tileUrl,
              markers: _buildMarkers(colorScheme),
            ),
          ),
        ],
      ),
    );
  }
}
