import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Generates custom [BitmapDescriptor] markers matching the OBCrew brand.
///
/// All markers are rendered programmatically via [Canvas] so no external
/// image assets are required. The results are cached after first generation.
class CustomMapMarkers {
  CustomMapMarkers._();

  static BitmapDescriptor? _driverMarkerCache;
  static BitmapDescriptor? _pickupMarkerCache;
  static BitmapDescriptor? _dropoffMarkerCache;

  // ── Public Factory Methods ─────────────────────────────────────────────────

  /// Circular teal vehicle beacon. Rotated by [headingDegrees] to face the
  /// direction of travel. Cached after first render.
  static Future<BitmapDescriptor> driverMarker({
    double headingDegrees = 0,
  }) async {
    if (_driverMarkerCache != null && headingDegrees == 0) {
      return _driverMarkerCache!;
    }
    final bitmap = await _renderDriverBeacon(headingDegrees);
    final descriptor = BitmapDescriptor.bytes(bitmap);
    if (headingDegrees == 0) _driverMarkerCache = descriptor;
    return descriptor;
  }

  /// Solid green pickup pin with an inner white circle. Cached.
  static Future<BitmapDescriptor> pickupMarker() async {
    _pickupMarkerCache ??= BitmapDescriptor.bytes(await _renderPin(
      fillColor: const Color(0xFF10B981),
      innerColor: Colors.white,
      labelChar: 'P',
    ));
    return _pickupMarkerCache!;
  }

  /// Solid red dropoff flag pin with an inner white circle. Cached.
  static Future<BitmapDescriptor> dropoffMarker() async {
    _dropoffMarkerCache ??= BitmapDescriptor.bytes(await _renderPin(
      fillColor: const Color(0xFFEF4444),
      innerColor: Colors.white,
      labelChar: 'D',
    ));
    return _dropoffMarkerCache!;
  }

  // ── Internal Renderers ──────────────────────────────────────────────────────

  static Future<ui.Image> _renderToImage({
    required int width,
    required int height,
    required void Function(Canvas canvas, Size size) painter,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    painter(canvas, Size(width.toDouble(), height.toDouble()));
    final picture = recorder.endRecording();
    return picture.toImage(width, height);
  }

  static Future<Uint8List> _imageToBytes(ui.Image image) async {
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  static Future<Uint8List> _renderDriverBeacon(double heading) async {
    const size = 64;
    final img = await _renderToImage(
      width: size,
      height: size,
      painter: (canvas, sz) {
        final cx = sz.width / 2;
        final cy = sz.height / 2;

        // Outer glow ring (Blue for driver live beacon)
        canvas.drawCircle(
          Offset(cx, cy),
          28,
          Paint()
            ..color = const Color(0xFF2563EB).withValues(alpha: 0.25)
            ..style = PaintingStyle.fill,
        );

        // Main blue disc
        canvas.drawCircle(
          Offset(cx, cy),
          20,
          Paint()
            ..color = const Color(0xFF2563EB)
            ..style = PaintingStyle.fill,
        );

        // White border ring
        canvas.drawCircle(
          Offset(cx, cy),
          20,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );

        // Directional arrow
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(_degreesToRadians(heading));
        final arrowPath = Path()
          ..moveTo(0, -13)
          ..lineTo(5, 3)
          ..lineTo(0, 0)
          ..lineTo(-5, 3)
          ..close();
        canvas.drawPath(
          arrowPath,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.fill,
        );
        canvas.restore();
      },
    );
    return _imageToBytes(img);
  }

  static Future<Uint8List> _renderPin({
    required Color fillColor,
    required Color innerColor,
    required String labelChar,
  }) async {
    const w = 48;
    const h = 64;
    final img = await _renderToImage(
      width: w,
      height: h,
      painter: (canvas, sz) {
        final cx = sz.width / 2;

        // Drop shadow
        canvas.drawCircle(
          Offset(cx, 35),
          18,
          Paint()
            ..color = fillColor.withValues(alpha: 0.30)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );

        // Pin circle
        canvas.drawCircle(
          Offset(cx, 22),
          18,
          Paint()
            ..color = fillColor
            ..style = PaintingStyle.fill,
        );

        // Inner circle
        canvas.drawCircle(
          Offset(cx, 22),
          9,
          Paint()
            ..color = innerColor
            ..style = PaintingStyle.fill,
        );

        // Pin tail
        final tailPath = Path()
          ..moveTo(cx - 6, 37)
          ..lineTo(cx + 6, 37)
          ..lineTo(cx, 58)
          ..close();
        canvas.drawPath(tailPath, Paint()..color = fillColor);

        // Label letter
        final tp = TextPainter(
          text: TextSpan(
            text: labelChar,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: fillColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, 22 - tp.height / 2));
      },
    );
    return _imageToBytes(img);
  }

  static double _degreesToRadians(double degrees) => degrees * 3.14159265 / 180;
}
