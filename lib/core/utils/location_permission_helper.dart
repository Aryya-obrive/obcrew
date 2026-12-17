import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../domain/entities/location_models.dart';
import '../../providers/location_provider.dart';

/// Ensures device GPS is enabled and location permission is granted before
/// streaming location or going Online.
class LocationPermissionHelper {
  LocationPermissionHelper._();

  static Future<bool> ensureLocationReady(
    BuildContext context,
    WidgetRef ref, {
    bool showDialogOnDenied = true,
  }) async {
    final repo = ref.read(locationRepositoryProvider);

    final serviceEnabled = await repo.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (showDialogOnDenied && context.mounted) {
        await _showActionDialog(
          context,
          title: 'Turn On GPS Location',
          message:
              'OBCREW needs your device GPS enabled to stream your location and dispatch nearby job requests.',
          actionLabel: 'Location Settings',
          onAction: () => Geolocator.openLocationSettings(),
        );
      }
      return false;
    }

    var status = await repo.checkPermission();
    if (status == LocationPermissionStatus.denied ||
        status == LocationPermissionStatus.notDetermined) {
      await ref.read(locationPermissionProvider.notifier).request();
      status = ref.read(locationPermissionProvider);
    }

    if (status == LocationPermissionStatus.granted) {
      return true;
    }

    if (showDialogOnDenied && context.mounted) {
      await _showActionDialog(
        context,
        title: 'Location Permission Required',
        message:
            'Please allow location access in App Settings so OBCREW can receive nearby job requests while you are Online.',
        actionLabel: 'Open Settings',
        onAction: () =>
            ref.read(locationPermissionProvider.notifier).openSettings(),
      );
    }
    return false;
  }

  static Future<void> _showActionDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2720),
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 12,
            height: 1.45,
            color: Color(0xFF78857F),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF78857F)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onAction();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD5E24A),
              foregroundColor: const Color(0xFF2A2720),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
