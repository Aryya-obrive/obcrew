import 'package:flutter/material.dart';
import '../../../domain/entities/service_area_models.dart';

class ServiceAreaMapCard extends StatefulWidget {
  final ServiceCity city;

  const ServiceAreaMapCard({
    super.key,
    required this.city,
  });

  @override
  State<ServiceAreaMapCard> createState() => _ServiceAreaMapCardState();
}

class _ServiceAreaMapCardState extends State<ServiceAreaMapCard> {
  double _zoomScale = 1.0;
  Offset _panOffset = Offset.zero;

  void _recenter() {
    setState(() {
      _zoomScale = 1.0;
      _panOffset = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F3EF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF2A2720).withValues(alpha: 0.3),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A2720).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(
          children: [
            // Interactive Vector Map Surface
            GestureDetector(
              onScaleUpdate: (details) {
                setState(() {
                  _zoomScale = (_zoomScale * details.scale).clamp(0.8, 2.5);
                  _panOffset += details.focalPointDelta;
                });
              },
              child: CustomPaint(
                size: Size.infinite,
                painter: _ServiceAreaMapPainter(
                  city: widget.city,
                  zoomScale: _zoomScale,
                  panOffset: _panOffset,
                ),
              ),
            ),

            // Top Status Badge
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF2A2720).withValues(alpha: 0.25),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF23865A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${widget.city.name} Operational Zone',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF263431),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Right Map Control (Recenter)
            Positioned(
              bottom: 12,
              right: 12,
              child: InkWell(
                onTap: _recenter,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF2A2720).withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.my_location_rounded,
                    size: 18,
                    color: Color(0xFF2A2720),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceAreaMapPainter extends CustomPainter {
  final ServiceCity city;
  final double zoomScale;
  final Offset panOffset;

  _ServiceAreaMapPainter({
    required this.city,
    required this.zoomScale,
    required this.panOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2 + panOffset.dx, size.height / 2 + panOffset.dy);
    canvas.scale(zoomScale);

    // Background fill
    final bgPaint = Paint()..color = const Color(0xFFEFF7F4);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: size.width * 2, height: size.height * 2),
      bgPaint,
    );

    // Stylized Street Grid Lines
    final roadPaint = Paint()
      ..color = const Color(0xFFD4E7DF)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final primaryRoadPaint = Paint()
      ..color = const Color(0xFFBFDED2)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke;

    // Draw arterial roads
    canvas.drawLine(const Offset(-180, -40), const Offset(180, 50), primaryRoadPaint);
    canvas.drawLine(const Offset(-120, -100), const Offset(140, 110), primaryRoadPaint);
    canvas.drawLine(const Offset(-60, 100), const Offset(80, -110), primaryRoadPaint);

    // Secondary streets
    for (double i = -160; i <= 160; i += 32) {
      canvas.drawLine(Offset(i, -120), Offset(i + 20, 120), roadPaint);
      canvas.drawLine(Offset(-160, i * 0.7), Offset(160, i * 0.7 + 15), roadPaint);
    }

    // Operational Zone Polygon (Shaded zone where trips are serviced)
    final zonePath = Path()
      ..moveTo(-110, -50)
      ..lineTo(30, -75)
      ..lineTo(120, -25)
      ..lineTo(95, 60)
      ..lineTo(-40, 75)
      ..lineTo(-105, 20)
      ..close();

    final zoneFill = Paint()
      ..color = const Color(0xFF2A2720).withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    final zoneBorder = Paint()
      ..color = const Color(0xFF2A2720)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    canvas.drawPath(zonePath, zoneFill);
    canvas.drawPath(zonePath, zoneBorder);

    // Active Driver Location Marker (Center)
    final ripplePaint = Paint()
      ..color = const Color(0xFF2A2720).withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, 18, ripplePaint);

    final markerBg = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, 9, markerBg);

    final markerCore = Paint()
      ..color = const Color(0xFF2A2720)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, 6, markerCore);

    // High Demand Hotspot Hub Pins
    _drawHotspot(canvas, const Offset(65, -35), 'Airport Hub');
    _drawHotspot(canvas, const Offset(-55, 30), 'Central Metro');
    _drawHotspot(canvas, const Offset(45, 40), 'Tech Hub');

    canvas.restore();
  }

  void _drawHotspot(Canvas canvas, Offset offset, String label) {
    final pinPaint = Paint()
      ..color = const Color(0xFF23865A)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(offset, 4.5, pinPaint);

    final whiteBorder = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(offset, 4.5, whiteBorder);
  }

  @override
  bool shouldRepaint(covariant _ServiceAreaMapPainter oldDelegate) {
    return oldDelegate.city != city ||
        oldDelegate.zoomScale != zoomScale ||
        oldDelegate.panOffset != panOffset;
  }
}

