import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../domain/entities/location_models.dart';

/// A rich, interactive vector map canvas that runs completely offline
/// without requiring active Google Cloud billing.
///
/// Features:
/// - Smooth pan and pinch-to-zoom via [InteractiveViewer]
/// - Styled city grid, highway arteries, and river in OBCrew brand colours
/// - Route polyline connecting Driver -> Pickup -> Dropoff
/// - Real-time rotating vehicle beacon following live GPS heading
/// - High-fidelity Pickup & Dropoff pins with label chips
class JobVectorMapCanvas extends StatefulWidget {
  final DriverLocation? driverLocation;
  final VoidCallback? onRecenter;

  const JobVectorMapCanvas({
    super.key,
    this.driverLocation,
    this.onRecenter,
  });

  @override
  State<JobVectorMapCanvas> createState() => _JobVectorMapCanvasState();
}

class _JobVectorMapCanvasState extends State<JobVectorMapCanvas> {
  late TransformationController _transformationController;

  // Normalized coordinate space on a 600x400 virtual map
  static const double _mapWidth = 600.0;
  static const double _mapHeight = 400.0;

  // Key locations in virtual canvas space
  final Offset _pickupPos = const Offset(280, 180);
  final Offset _dropoffPos = const Offset(490, 310);

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController();

    // Initial camera position centered on driver / pickup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerOnDriver();
    });
  }

  @override
  void didUpdateWidget(covariant JobVectorMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Smoothly follow driver when location updates
    if (widget.driverLocation != oldWidget.driverLocation) {
      setState(() {});
    }
  }

  void _centerOnDriver() {
    // Center the 600x400 canvas inside the viewport
    _transformationController.value =
        Matrix4.translationValues(-120.0, -70.0, 0.0);
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  // Derive driver canvas position from GPS delta or default near pickup
  Offset _getDriverCanvasPosition() {
    if (widget.driverLocation == null) {
      return const Offset(190, 150);
    }
    // S.G. Highway base anchor: 23.0167, 72.5520 maps to (190, 150)
    final dLat = widget.driverLocation!.latitude - 23.0167;
    final dLng = widget.driverLocation!.longitude - 72.5520;
    return Offset(
      190.0 + (dLng * 8000.0).clamp(-80.0, 120.0),
      150.0 - (dLat * 8000.0).clamp(-80.0, 120.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final driverPos = _getDriverCanvasPosition();
    final heading = widget.driverLocation?.heading ?? 45.0;

    return Stack(
      children: [
        // Pan & Zoom interactive map surface
        InteractiveViewer(
          transformationController: _transformationController,
          minScale: 0.75,
          maxScale: 2.5,
          boundaryMargin: const EdgeInsets.all(120),
          child: SizedBox(
            width: _mapWidth,
            height: _mapHeight,
            child: Stack(
              children: [
                // Custom drawn roads, rivers, landmarks, and route polyline
                CustomPaint(
                  size: const Size(_mapWidth, _mapHeight),
                  painter: _VectorMapPainter(
                    driverPos: driverPos,
                    pickupPos: _pickupPos,
                    dropoffPos: _dropoffPos,
                    pulseValue: 0.6,
                  ),
                ),

                // Pickup Pin Marker
                Positioned(
                  left: _pickupPos.dx - 18,
                  top: _pickupPos.dy - 36,
                  child: _buildPin(
                    label: 'PICKUP',
                    sublabel: 'S.G. Highway',
                    color: const Color(0xFF2A2720),
                    icon: Icons.storefront_rounded,
                  ),
                ),

                // Dropoff Pin Marker
                Positioned(
                  left: _dropoffPos.dx - 18,
                  top: _dropoffPos.dy - 36,
                  child: _buildPin(
                    label: 'DROPOFF',
                    sublabel: 'Vadodara Station',
                    color: const Color(0xFF2A2720),
                    icon: Icons.flag_rounded,
                  ),
                ),

                // Driver Rotating Vehicle Beacon Marker
                Positioned(
                  left: driverPos.dx - 18,
                  top: driverPos.dy - 18,
                  child: _buildDriverBeacon(heading),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDriverBeacon(double headingDegrees) {
    return Transform.rotate(
      angle: headingDegrees * (math.pi / 180.0),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFF2A2720),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2A2720).withValues(alpha: 0.4),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.navigation_rounded,
          color: Colors.white,
          size: 18,
        ),
      ),
    );
  }

  Widget _buildPin({
    required String label,
    required String sublabel,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Label Tag
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 4,
              ),
            ],
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: 0.4,
            ),
          ),
        ),
        const SizedBox(height: 2),
        // Pin Head
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 14),
        ),
      ],
    );
  }
}

class _VectorMapPainter extends CustomPainter {
  final Offset driverPos;
  final Offset pickupPos;
  final Offset dropoffPos;
  final double pulseValue;

  _VectorMapPainter({
    required this.driverPos,
    required this.pickupPos,
    required this.dropoffPos,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Soft map canvas background
    final bgPaint = Paint()..color = const Color(0xFFF4F9F7);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. City blocks & parks
    final parkPaint = Paint()..color = const Color(0xFFD4EEE5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(40, 50, 100, 70),
        const Radius.circular(8),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(210, 240, 120, 80),
        const Radius.circular(8),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(360, 60, 110, 60),
        const Radius.circular(8),
      ),
      parkPaint,
    );

    // 3. Water body (Sabarmati River curve)
    final riverPaint = Paint()
      ..color = const Color(0xFFA8D8D4).withValues(alpha: 0.7)
      ..strokeWidth = 24
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final riverPath = Path()
      ..moveTo(140, 0)
      ..cubicTo(160, 120, 120, 250, 160, size.height);
    canvas.drawPath(riverPath, riverPaint);

    // 4. Secondary street grid (thin grey lines)
    final gridPaint = Paint()
      ..color = const Color(0xFFE5EDE9)
      ..strokeWidth = 1.5;

    for (double x = 40; x < size.width; x += 55) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 40; y < size.height; y += 50) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // 5. Major Highway Artery (S.G. Highway diagonal corridor)
    final highwayCasing = Paint()
      ..color = const Color(0xFF8DC7BC)
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final highwayCore = Paint()
      ..color = Colors.white
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final highwayPath = Path()
      ..moveTo(60, 360)
      ..lineTo(220, 220)
      ..lineTo(340, 160)
      ..lineTo(560, 100);

    canvas.drawPath(highwayPath, highwayCasing);
    canvas.drawPath(highwayPath, highwayCore);

    // 6. Connecting Highway to Vadodara
    final expresswayPath = Path()
      ..moveTo(340, 160)
      ..quadraticBezierTo(400, 220, dropoffPos.dx, dropoffPos.dy);

    canvas.drawPath(expresswayPath, highwayCasing);
    canvas.drawPath(expresswayPath, highwayCore);

    // 7. Route Polyline (Teal glowing line: Driver -> Pickup -> Dropoff)
    final routeGlow = Paint()
      ..color = const Color(0xFF2A2720).withValues(alpha: 0.25)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final routeCore = Paint()
      ..color = const Color(0xFF2A2720)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final routePath = Path()
      ..moveTo(driverPos.dx, driverPos.dy)
      ..quadraticBezierTo(
        (driverPos.dx + pickupPos.dx) / 2 + 10,
        (driverPos.dy + pickupPos.dy) / 2 - 10,
        pickupPos.dx,
        pickupPos.dy,
      )
      ..quadraticBezierTo(
        380,
        220,
        dropoffPos.dx,
        dropoffPos.dy,
      );

    canvas.drawPath(routePath, routeGlow);
    canvas.drawPath(routePath, routeCore);

    // 8. Pulsing ring around Pickup point
    final pulsePaint = Paint()
      ..color =
          const Color(0xFF2A2720).withValues(alpha: 0.3 * (1.0 - pulseValue))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pickupPos, 12 + (pulseValue * 10), pulsePaint);
  }

  @override
  bool shouldRepaint(covariant _VectorMapPainter oldDelegate) => true;
}
