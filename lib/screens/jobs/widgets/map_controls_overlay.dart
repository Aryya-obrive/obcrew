import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Floating overlay controls rendered on top of the Google Map.
///
/// Placed inside a [Stack] over the map with [IgnorePointer] on non-interactive
/// decorations. All tappable elements use [GestureDetector] with an opaque hit
/// test so they do not compete with map panning gestures.
class MapControlsOverlay extends StatelessWidget {
  /// Called when the "Recenter" button is tapped. The parent widget
  /// supplies the [GoogleMapController] animation logic.
  final VoidCallback onRecenter;

  /// Called when the "Overview" button is tapped to zoom out and show the
  /// full route from driver to pickup.
  final VoidCallback onRouteOverview;

  /// Whether the recenter button should show as "active" (map is centred on
  /// driver) or "idle" (map has been panned away).
  final bool isCentred;

  /// Optional live booking distance in km and duration in minutes.
  final double? distanceKm;
  final int? durationMinutes;

  const MapControlsOverlay({
    super.key,
    required this.onRecenter,
    required this.onRouteOverview,
    this.isCentred = true,
    this.distanceKm,
    this.durationMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // ── Top-right: Recenter button ────────────────────────────────────
          _MapControlButton(
            icon: Icons.my_location_rounded,
            tooltip: 'Re-centre on my location',
            isActive: isCentred,
            onTap: onRecenter,
          ),

          const Spacer(),

          // ── Bottom-right: Route Overview button ───────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Route distance / ETA badge (only shown when live metrics exist)
              if (distanceKm != null)
                _RouteInfoBadge(
                  distanceKm: distanceKm! % 1 == 0
                      ? distanceKm!.toStringAsFixed(0)
                      : distanceKm!.toStringAsFixed(1),
                  etaMin: (durationMinutes ?? (distanceKm! * 3).round()).toString(),
                )
              else
                const SizedBox.shrink(),

              // Fit-bounds button
              _MapControlButton(
                icon: Icons.fit_screen_rounded,
                tooltip: 'Show full route',
                isActive: false,
                onTap: onRouteOverview,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Sub-components ─────────────────────────────────────────────────────────────

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isActive;
  final VoidCallback onTap;

  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF2A2720) : Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: 20,
            color: isActive ? Colors.white : const Color(0xFF2A2720),
          ),
        ),
      ),
    );
  }
}

class _RouteInfoBadge extends StatelessWidget {
  final String distanceKm;
  final String etaMin;

  const _RouteInfoBadge({
    required this.distanceKm,
    required this.etaMin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.route_rounded,
            size: 14,
            color: Color(0xFF2A2720),
          ),
          const SizedBox(width: 5),
          Text(
            '$distanceKm km  •  ${_minsToReadable(etaMin)}',
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF263431),
            ),
          ),
        ],
      ),
    );
  }

  String _minsToReadable(String mins) {
    final m = int.tryParse(mins) ?? 0;
    if (m < 60) return '$m min';
    return '${m ~/ 60}h ${m % 60}m';
  }
}

