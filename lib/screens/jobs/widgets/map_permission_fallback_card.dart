import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/entities/location_models.dart';
import '../../../providers/location_provider.dart';

/// Shown inside the map card when location permission is not yet granted or
/// when location services are disabled on the device.
///
/// Provides contextual messaging and a single primary action button — either
/// requesting permission or opening app settings.
class MapPermissionFallbackCard extends ConsumerWidget {
  /// The status that caused the fallback to be displayed.
  final LocationPermissionStatus status;

  const MapPermissionFallbackCard({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFF2FAF7),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFDDF5EE),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _iconFor(status),
              size: 30,
              color: const Color(0xFF1A817F),
            ),
          ),

          const SizedBox(height: 14),

          // Title
          Text(
            _titleFor(status),
            style: const TextStyle(
              fontFamily: 'Microgramma',
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A817F),
              letterSpacing: 0.3,
            ),
          ),

          const SizedBox(height: 6),

          // Subtitle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _subtitleFor(status),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Michroma',
                fontSize: 10,
                color: Color(0xFF7E9E97),
                height: 1.45,
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Action Button
          if (status != LocationPermissionStatus.granted)
            SizedBox(
              height: 40,
              child: ElevatedButton.icon(
                onPressed: () => _handleAction(ref, status),
                icon: const Icon(Icons.my_location_rounded, size: 16),
                label: Text(
                  _actionLabelFor(status),
                  style: const TextStyle(
                    fontFamily: 'Microgramma',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A817F),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  IconData _iconFor(LocationPermissionStatus s) {
    switch (s) {
      case LocationPermissionStatus.serviceDisabled:
        return Icons.gps_off_rounded;
      case LocationPermissionStatus.permanentlyDenied:
        return Icons.location_off_rounded;
      default:
        return Icons.location_on_outlined;
    }
  }

  String _titleFor(LocationPermissionStatus s) {
    switch (s) {
      case LocationPermissionStatus.serviceDisabled:
        return 'GPS Disabled';
      case LocationPermissionStatus.permanentlyDenied:
        return 'Location Blocked';
      case LocationPermissionStatus.denied:
        return 'Location Required';
      default:
        return 'Enable Location';
    }
  }

  String _subtitleFor(LocationPermissionStatus s) {
    switch (s) {
      case LocationPermissionStatus.serviceDisabled:
        return 'Turn on device location services to see your position on the map.';
      case LocationPermissionStatus.permanentlyDenied:
        return 'Open Settings and allow OBCREW to access your location for live navigation.';
      default:
        return 'OBCREW needs location access to show your position and guide you to pickups.';
    }
  }

  String _actionLabelFor(LocationPermissionStatus s) {
    switch (s) {
      case LocationPermissionStatus.serviceDisabled:
        return 'Open Settings';
      case LocationPermissionStatus.permanentlyDenied:
        return 'Open Settings';
      default:
        return 'Enable Location';
    }
  }

  Future<void> _handleAction(WidgetRef ref, LocationPermissionStatus s) async {
    final notifier = ref.read(locationPermissionProvider.notifier);
    if (s == LocationPermissionStatus.permanentlyDenied ||
        s == LocationPermissionStatus.serviceDisabled) {
      await notifier.openSettings();
    } else {
      await notifier.request();
    }
  }
}

