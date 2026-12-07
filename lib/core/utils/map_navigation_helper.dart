import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/booking_models.dart';

/// Launches external native turn-by-turn navigation (Google Maps)
/// for active Driver and Mechanic bookings.
class MapNavigationHelper {
  MapNavigationHelper._();

  /// Resolves the target coordinates for [booking]:
  /// - Before trip start (`PENDING`, `DISPATCHED`, `ACCEPTED`, `ARRIVED`): Pickup location.
  /// - During trip (`IN_PROGRESS`) with drop-off coords: Drop-off location.
  /// - Fallback: Pickup location.
  static ({double? lat, double? lng, bool isDropoff}) resolveTarget(
    BookingItem booking,
  ) {
    if (booking.status == BookingStatus.inProgress &&
        booking.dropoffLat != null &&
        booking.dropoffLng != null) {
      return (
        lat: booking.dropoffLat,
        lng: booking.dropoffLng,
        isDropoff: true,
      );
    }
    return (
      lat: booking.pickupLat,
      lng: booking.pickupLng,
      isDropoff: false,
    );
  }

  /// Opens Google Maps turn-by-turn driving navigation to ([lat], [lng]).
  /// Uses native `google.navigation:` intent on Android with cross-platform
  /// HTTPS `maps/dir` fallback.
  static Future<bool> openTurnByTurn({
    required double lat,
    required double lng,
  }) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final navUri = Uri.parse('google.navigation:q=$lat,$lng&mode=d');
      try {
        if (await canLaunchUrl(navUri)) {
          return await launchUrl(navUri, mode: LaunchMode.externalApplication);
        }
      } catch (_) {
        // Fall through to universal HTTPS Maps URL
      }
    }

    final webUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
    try {
      if (await canLaunchUrl(webUri)) {
        return await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      return false;
    }
    return false;
  }
}
