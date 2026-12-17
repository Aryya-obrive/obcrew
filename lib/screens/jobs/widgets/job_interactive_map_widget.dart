import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/utils/map_style_constants.dart';
import '../../../data/services/routing_service.dart';
import '../../../domain/entities/location_models.dart';
import '../../../providers/location_provider.dart';
import 'custom_map_markers.dart';
import 'job_vector_map_canvas.dart';
import 'map_controls_overlay.dart';
import 'map_permission_fallback_card.dart';

/// The primary map component embedded inside [JobsScreen].
///
/// **Responsibilities:**
///   1. Checks for a valid Maps API key — renders the map or a styled
///      placeholder if the key is absent (safe for test & CI environments).
///   2. Observes [locationPermissionProvider] — shows [MapPermissionFallbackCard]
///      for denied / service-disabled states.
///   3. Observes [driverLocationStreamProvider] — updates the driver marker and
///      smoothly animates the camera as the driver moves.
///   4. Renders the job route: pickup marker, dropoff marker, and a teal polyline.
///   5. Provides [MapControlsOverlay] for Recenter and Route-Overview FABs.
///   6. Configures [EagerGestureRecognizer] so map panning does not conflict
///      with the parent [SingleChildScrollView] in [JobsScreen].
class JobInteractiveMapWidget extends ConsumerStatefulWidget {
  /// Height of the entire map card container.
  final double height;
  final double? pickupLat;
  final double? pickupLng;
  final String? pickupAddress;
  final double? dropoffLat;
  final double? dropoffLng;
  final String? dropoffAddress;
  final double? distanceKm;
  final int? durationMinutes;
  final String pickupMarkerTitle;

  const JobInteractiveMapWidget({
    super.key,
    this.height = 270,
    this.pickupLat,
    this.pickupLng,
    this.pickupAddress,
    this.dropoffLat,
    this.dropoffLng,
    this.dropoffAddress,
    this.distanceKm,
    this.durationMinutes,
    this.pickupMarkerTitle = 'Pickup',
  });

  @override
  ConsumerState<JobInteractiveMapWidget> createState() =>
      _JobInteractiveMapWidgetState();
}

class _JobInteractiveMapWidgetState
    extends ConsumerState<JobInteractiveMapWidget> {
  GoogleMapController? _mapController;

  // Map display state
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  final RoutingService _routingService = RoutingService();
  List<LatLng>? _roadPolylinePoints;
  double? _roadDistanceKm;
  int? _roadDurationMin;
  bool _isCentred = true;
  bool _useGoogleMaps = false;
  bool _hasAnimatedToInitialDriver = false;
  LatLng? _lastDriverLatLng;

  // Default camera position (used before GPS fix or active booking)
  static const CameraPosition _initialCamera = CameraPosition(
    target: LatLng(28.6139, 77.2090),
    zoom: 13.0,
  );

  LatLng? get _pickupLatLng =>
      (widget.pickupLat != null && widget.pickupLng != null)
          ? LatLng(widget.pickupLat!, widget.pickupLng!)
          : null;

  LatLng? get _dropoffLatLng =>
      (widget.dropoffLat != null && widget.dropoffLng != null)
          ? LatLng(widget.dropoffLat!, widget.dropoffLng!)
          : null;

  bool get _hasApiKey {
    if (!dotenv.isInitialized) return false;
    final key = dotenv.maybeGet('MAPS_API_KEY') ?? '';
    return key.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _useGoogleMaps = _hasApiKey;
    // Pre-warm marker icons so booking pins render immediately
    CustomMapMarkers.pickupMarker();
    CustomMapMarkers.dropoffMarker();
  }

  @override
  void didUpdateWidget(covariant JobInteractiveMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pickupLat != widget.pickupLat ||
        oldWidget.pickupLng != widget.pickupLng ||
        oldWidget.dropoffLat != widget.dropoffLat ||
        oldWidget.dropoffLng != widget.dropoffLng) {
      _loadBookingMarkers();
      _buildPolyline();
      _fetchRoadRoute();
      _fitRouteBounds();
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final permission = ref.watch(locationPermissionProvider);
    final locationAsync = ref.watch(driverLocationStreamProvider);

    // Live location → update markers + camera when position changes
    locationAsync.whenData((location) {
      final pos = location.latLng;
      if (_lastDriverLatLng == null ||
          _lastDriverLatLng!.latitude != pos.latitude ||
          _lastDriverLatLng!.longitude != pos.longitude) {
        _lastDriverLatLng = pos;
        _updateDriverMarker(location);
        if (_isCentred) {
          _animateCameraToDriver(pos);
        }
      }
    });

    return Container(
      width: double.infinity,
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: _buildContent(permission),
    );
  }

  Widget _buildContent(LocationPermissionStatus permission) {
    // Permission states that block the map.
    if (permission == LocationPermissionStatus.serviceDisabled ||
        permission == LocationPermissionStatus.denied ||
        permission == LocationPermissionStatus.permanentlyDenied) {
      return MapPermissionFallbackCard(status: permission);
    }

    final driverLocation = ref.watch(driverLocationStreamProvider).value;

    // Compute live distance to pickup when booking.distanceKm is not provided
    double? displayDistanceKm = widget.distanceKm ?? _roadDistanceKm;
    int? displayDurationMin = widget.durationMinutes ?? _roadDurationMin;
    if (displayDistanceKm == null &&
        driverLocation != null &&
        _pickupLatLng != null) {
      final meters = Geolocator.distanceBetween(
        driverLocation.latitude,
        driverLocation.longitude,
        _pickupLatLng!.latitude,
        _pickupLatLng!.longitude,
      );
      displayDistanceKm = meters / 1000.0;
      displayDurationMin ??= (displayDistanceKm * 3).round().clamp(1, 999);
    }

    // Render the interactive map (Vector or Google Maps)
    return Stack(
      children: [
        if (_useGoogleMaps && _hasApiKey)
          _buildGoogleMap(driverLocation)
        else
          JobVectorMapCanvas(
            driverLocation: driverLocation,
            onRecenter: _recenter,
          ),

        // Floating controls (Recenter FAB, Overview FAB, Route info badge)
        Positioned.fill(
          child: MapControlsOverlay(
            onRecenter: _recenter,
            onRouteOverview: _fitRouteBounds,
            isCentred: _isCentred,
            distanceKm: displayDistanceKm,
            durationMinutes: displayDurationMin,
          ),
        ),

        // Map Source Switcher Pill: [Interactive Map ⇄ Google Maps]
        Positioned(
          top: 10,
          left: 12,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _useGoogleMaps = !_useGoogleMaps;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF8CD8C9),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _useGoogleMaps ? Icons.map_rounded : Icons.layers_outlined,
                    size: 13,
                    color: const Color(0xFF2A2720),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _useGoogleMaps ? 'Google Maps' : 'Interactive Map',
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263431),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.swap_horiz_rounded,
                    size: 14,
                    color: Color(0xFF78857F),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleMap(DriverLocation? driverLocation) {
    final initialTarget =
        _pickupLatLng ?? driverLocation?.latLng ?? _initialCamera.target;
    final initialZoom =
        (_pickupLatLng != null || driverLocation != null) ? 14.5 : 13.0;

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: initialTarget,
        zoom: initialZoom,
      ),
      mapType: MapType.normal,
      style: obcrewMapStyle,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: false,
      mapToolbarEnabled: false,
      markers: _markers,
      polylines: _polylines,
      onMapCreated: _onMapCreated,
      onCameraMove: (_) {
        // User panned away — deactivate recenter highlight.
        if (_isCentred) setState(() => _isCentred = false);
      },
      // EagerGestureRecognizer: allows the map to handle all pointer events
      // before the parent SingleChildScrollView intercepts them.
      gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
        Factory<OneSequenceGestureRecognizer>(
          () => EagerGestureRecognizer(),
        ),
      },
    );
  }

  // ── Map Lifecycle ─────────────────────────────────────────────────────────

  Future<void> _onMapCreated(GoogleMapController controller) async {
    _mapController = controller;

    final driverLocation = ref.read(driverLocationStreamProvider).value;
    if (driverLocation != null) {
      await _updateDriverMarker(driverLocation);
    }

    await _loadBookingMarkers();
    _buildPolyline();
    _fetchRoadRoute();

    if (_pickupLatLng != null || _dropoffLatLng != null) {
      _fitRouteBounds();
    } else if (driverLocation != null) {
      _hasAnimatedToInitialDriver = true;
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(driverLocation.latLng, 14.5),
      );
    }
  }

  // ── Marker Management ─────────────────────────────────────────────────────

  Future<void> _loadBookingMarkers() async {
    final pickup = _pickupLatLng;
    final dropoff = _dropoffLatLng;

    final pickupIcon = pickup != null ? await CustomMapMarkers.pickupMarker() : null;
    final dropoffIcon = dropoff != null ? await CustomMapMarkers.dropoffMarker() : null;

    if (!mounted) return;
    setState(() {
      final driverOnly =
          _markers.where((m) => m.markerId.value == 'driver').toSet();
      _markers = {
        ...driverOnly,
        if (pickup != null && pickupIcon != null)
          Marker(
            markerId: const MarkerId('pickup'),
            position: pickup,
            icon: pickupIcon,
            infoWindow: InfoWindow(
              title: widget.pickupMarkerTitle,
              snippet: widget.pickupAddress ?? widget.pickupMarkerTitle,
            ),
          ),
        if (dropoff != null && dropoffIcon != null)
          Marker(
            markerId: const MarkerId('dropoff'),
            position: dropoff,
            icon: dropoffIcon,
            infoWindow: InfoWindow(
              title: 'Drop-off',
              snippet: widget.dropoffAddress ?? 'Destination',
            ),
          ),
      };
    });
  }

  Future<void> _updateDriverMarker(DriverLocation location) async {
    final driverIcon =
        await CustomMapMarkers.driverMarker(headingDegrees: location.heading);

    if (!mounted) return;
    setState(() {
      _markers = {
        // Keep pickup & dropoff markers, add / update driver marker.
        ..._markers.where((m) => m.markerId.value != 'driver'),
        Marker(
          markerId: const MarkerId('driver'),
          position: location.latLng,
          icon: driverIcon,
          rotation: location.heading,
          flat: true,
          anchor: const Offset(0.5, 0.5),
          infoWindow: const InfoWindow(title: 'You'),
        ),
      };
    });
    _buildPolyline();
  }

  Future<void> _fetchRoadRoute() async {
    final driverMarker = _markers.where((m) => m.markerId.value == 'driver');
    final driverPos = driverMarker.isNotEmpty
        ? driverMarker.first.position
        : ref.read(driverLocationStreamProvider).value?.latLng;

    final origin = driverPos ?? _pickupLatLng;
    final destination = _dropoffLatLng ?? _pickupLatLng;
    if (origin == null || destination == null || origin == destination) {
      return;
    }

    final result = await _routingService.fetchDirections(
      origin: origin,
      destination: destination,
    );
    if (!mounted || result == null) return;

    setState(() {
      _roadPolylinePoints = result.points;
      _roadDistanceKm = result.distanceKm;
      _roadDurationMin = result.durationMinutes;
    });
    _buildPolyline();
  }

  void _buildPolyline() {
    final points = <LatLng>[];
    if (_roadPolylinePoints != null && _roadPolylinePoints!.length >= 2) {
      points.addAll(_roadPolylinePoints!);
    } else {
      final driverMarker = _markers.where((m) => m.markerId.value == 'driver');
      if (driverMarker.isNotEmpty) points.add(driverMarker.first.position);
      if (_pickupLatLng != null) points.add(_pickupLatLng!);
      if (_dropoffLatLng != null) points.add(_dropoffLatLng!);
    }

    setState(() {
      if (points.length < 2) {
        _polylines = {};
        return;
      }
      _polylines = {
        Polyline(
          polylineId: const PolylineId('job_route'),
          points: points,
          color: const Color(0xFF2A2720),
          width: 4,
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ),
      };
    });
  }

  // ── Camera Controls ───────────────────────────────────────────────────────

  Future<void> _animateCameraToDriver(LatLng position) async {
    if (_pickupLatLng != null) {
      _fitRouteBounds();
      return;
    }
    if (!_hasAnimatedToInitialDriver) {
      _hasAnimatedToInitialDriver = true;
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(position, 14.5),
      );
      return;
    }
    await _mapController?.animateCamera(
      CameraUpdate.newLatLng(position),
    );
  }

  void _recenter() {
    setState(() => _isCentred = true);
    final driverMarker = _markers.where((m) => m.markerId.value == 'driver');
    if (driverMarker.isNotEmpty) {
      _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: driverMarker.first.position,
            zoom: 16.0,
          ),
        ),
      );
    }
  }

  void _fitRouteBounds() {
    final points = <LatLng>[];
    final driverMarker = _markers.where((m) => m.markerId.value == 'driver');
    if (driverMarker.isNotEmpty) points.add(driverMarker.first.position);
    if (_pickupLatLng != null) points.add(_pickupLatLng!);
    if (_dropoffLatLng != null) points.add(_dropoffLatLng!);

    if (points.isEmpty) return;
    if (points.length == 1) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(points.first, 15.0),
      );
      return;
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    // Ensure a small padding delta if points are identical
    if ((maxLat - minLat).abs() < 0.0005) {
      minLat -= 0.001;
      maxLat += 0.001;
    }
    if ((maxLng - minLng).abs() < 0.0005) {
      minLng -= 0.001;
      maxLng += 0.001;
    }

    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        48, // padding in logical pixels
      ),
    );
  }
}

