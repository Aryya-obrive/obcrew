import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/entities/partner_type.dart';

class JobsScreen extends StatefulWidget {
  final PartnerType partnerType;
  final VoidCallback? onBack;

  const JobsScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.onBack,
  });

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  int _secondsRemaining = 25;
  Timer? _timer;
  bool _isDeclined = false;
  bool _isAccepted = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        _timer?.cancel();
        setState(() {
          _isDeclined = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _handleDecline() {
    _timer?.cancel();
    setState(() {
      _isDeclined = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Request declined. Waiting for incoming trips...'),
        backgroundColor: const Color(0xFF374151),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: const Color(0xFF6EE7B7),
          onPressed: () {
            setState(() {
              _isDeclined = false;
              _secondsRemaining = 25;
            });
            _startCountdown();
          },
        ),
      ),
    );
  }

  void _handleAccept() {
    _timer?.cancel();
    setState(() {
      _isAccepted = true;
    });

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                color: Color(0xFFE8F5F1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primaryMedium,
                size: 38,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Trip Accepted!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Navigating to pickup point:\nS.G. Highway, Ahmedabad',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('START NAVIGATION', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = widget.partnerType == PartnerType.driver;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      appBar: _buildAppBar(isDriver),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopBannerCard(isDriver),
            const SizedBox(height: 14),
            _buildStylizedMapCard(),
            const SizedBox(height: 14),
            _buildTripEstimatesBar(),
            const SizedBox(height: 14),
            _buildTripDetailsCard(isDriver),
            const SizedBox(height: 14),
            _buildProTipCard(),
            const SizedBox(height: 18),
            _buildActionButtons(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDriver) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary, size: 24),
        onPressed: () {
          if (widget.onBack != null) {
            widget.onBack!();
          } else if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        },
      ),
      centerTitle: true,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'OBCREW',
            style: TextStyle(
              fontFamily: 'Microgramma',
              color: AppColors.primary,
              fontWeight: FontWeight.w900,
              fontSize: 16,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isDriver ? 'DRIVER PARTNER' : 'MECHANIC PARTNER',
            style: const TextStyle(
              fontFamily: 'Microgramma',
              color: AppColors.primaryMedium,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary, size: 24),
              onPressed: () {},
            ),
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF3B30),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildTopBannerCard(bool isDriver) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF00392F),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00392F).withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'New Job Request',
                style: TextStyle(
                  color: Color(0xFF6EE7B7),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isDriver ? 'One Way Trip' : 'Breakdown Assistance',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.access_time_rounded, color: Colors.white, size: 16),
                    const SizedBox(width: 5),
                    Text(
                      '${_secondsRemaining}s',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'Auto decline in',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStylizedMapCard() {
    return Container(
      width: double.infinity,
      height: 220,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F7F5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Vector Map Canvas with roads & green patches
            Positioned.fill(
              child: CustomPaint(
                painter: _VectorRouteMapPainter(),
              ),
            ),

            // Pickup Indicator Pill (Top Left)
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'Pickup',
                          style: TextStyle(
                            color: Color(0xFF10B981),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'S.G. Highway\nAhmedabad',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Drop Indicator Pill (Bottom Right)
            Positioned(
              bottom: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'Drop',
                          style: TextStyle(
                            color: Color(0xFFEF4444),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Vadodara\nRailway Station',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Distance Pill (Bottom Left)
            Positioned(
              bottom: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.alt_route_rounded, size: 16, color: AppColors.textPrimary),
                    SizedBox(width: 4),
                    Text(
                      '114 km',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripEstimatesBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: const [
                Text(
                  'Estimated Fare',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
                SizedBox(height: 4),
                Text(
                  '₹1,250.00',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0D5341),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 32, width: 1, color: const Color(0xFFE5E7EB)),
          Expanded(
            child: Column(
              children: const [
                Text(
                  'Distance',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
                SizedBox(height: 4),
                Text(
                  '114 km',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Container(height: 32, width: 1, color: const Color(0xFFE5E7EB)),
          Expanded(
            child: Column(
              children: const [
                Text(
                  'Estimated Time',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                ),
                SizedBox(height: 4),
                Text(
                  '2h 15m',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripDetailsCard(bool isDriver) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildDetailRow(
            icon: isDriver ? Icons.directions_car_filled_rounded : Icons.handyman_rounded,
            title: isDriver ? 'Vehicle Type' : 'Service Type',
            value: isDriver ? 'Sedan' : 'Mechanical Diagnostics & Repair',
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          _buildDetailRow(
            icon: Icons.person_rounded,
            title: isDriver ? 'Passenger' : 'Customer',
            value: isDriver ? '1 Person' : 'Individual Vehicle Owner',
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          _buildDetailRow(
            icon: Icons.work_rounded,
            title: 'Trip Type',
            value: isDriver ? 'One Way' : 'Emergency Assistance',
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          _buildDetailRow(
            customIcon: const Text(
              '₹',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D5341),
              ),
            ),
            title: 'Payment Method',
            value: 'Cash',
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    IconData? icon,
    Widget? customIcon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5F1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: customIcon ?? Icon(icon, color: const Color(0xFF0D5341), size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProTipCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF5F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD4EBE4)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFD4EBE4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.stars_rounded, color: Color(0xFF0D5341), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Pro Tip',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0D5341),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Accept more trips to unlock higher earnings and incentives.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 54,
            child: OutlinedButton(
              onPressed: _isDeclined ? null : _handleDecline,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFE5E7EB)),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 6),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isDeclined ? 'DECLINED' : 'DECLINE',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: _isDeclined ? AppColors.textMuted : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'See other requests',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _isAccepted ? null : _handleAccept,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00392F),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 6),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isAccepted ? 'ACCEPTED' : 'ACCEPT TRIP',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Start earning',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF6EE7B7),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Custom painter for rendering stylized map roads, greenery, and highway route.
class _VectorRouteMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFFF0F5F2);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Subtle green park patches
    final parkPaint = Paint()..color = const Color(0xFFE2EFE9);
    canvas.drawCircle(Offset(size.width * 0.25, size.height * 0.75), 45, parkPaint);
    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.3), 55, parkPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.45, size.height * 0.1, 70, 45),
        const Radius.circular(16),
      ),
      parkPaint,
    );

    // Secondary Roads (soft grey-white grid lines)
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4.5
      ..style = PaintingStyle.stroke;

    final roadPath = Path();
    // Horizontal streets
    roadPath.moveTo(0, size.height * 0.25);
    roadPath.lineTo(size.width, size.height * 0.35);
    roadPath.moveTo(0, size.height * 0.65);
    roadPath.lineTo(size.width, size.height * 0.6);
    roadPath.moveTo(0, size.height * 0.85);
    roadPath.lineTo(size.width, size.height * 0.9);

    // Vertical streets
    roadPath.moveTo(size.width * 0.3, 0);
    roadPath.lineTo(size.width * 0.35, size.height);
    roadPath.moveTo(size.width * 0.7, 0);
    roadPath.lineTo(size.width * 0.65, size.height);

    canvas.drawPath(roadPath, roadPaint);

    // Main Highway Route (Curved Emerald Green line from Pickup to Drop)
    final routePaint = Paint()
      ..color = const Color(0xFF10B981)
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final startPoint = Offset(size.width * 0.3, size.height * 0.7);
    final endPoint = Offset(size.width * 0.65, size.height * 0.3);

    final highwayPath = Path();
    highwayPath.moveTo(startPoint.dx, startPoint.dy);
    // Smooth highway curves
    highwayPath.cubicTo(
      size.width * 0.36,
      size.height * 0.68,
      size.width * 0.44,
      size.height * 0.72,
      size.width * 0.45,
      size.height * 0.55,
    );
    highwayPath.cubicTo(
      size.width * 0.46,
      size.height * 0.38,
      size.width * 0.55,
      size.height * 0.35,
      endPoint.dx,
      endPoint.dy,
    );

    canvas.drawPath(highwayPath, routePaint);

    // Pickup Ring (White circle with green outline and dot)
    final pickupRingPaint = Paint()
      ..color = const Color(0xFF10B981)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(startPoint, 8, Paint()..color = Colors.white);
    canvas.drawCircle(startPoint, 8, pickupRingPaint);
    canvas.drawCircle(startPoint, 3.5, Paint()..color = const Color(0xFF10B981));

    // Drop Pin (Red pin indicator)
    final dropPinPaint = Paint()..color = const Color(0xFFEF4444);
    canvas.drawCircle(Offset(endPoint.dx, endPoint.dy - 12), 8, dropPinPaint);
    final dropPinPath = Path()
      ..moveTo(endPoint.dx - 6, endPoint.dy - 10)
      ..lineTo(endPoint.dx, endPoint.dy)
      ..lineTo(endPoint.dx + 6, endPoint.dy - 10)
      ..close();
    canvas.drawPath(dropPinPath, dropPinPaint);
    canvas.drawCircle(Offset(endPoint.dx, endPoint.dy - 12), 3, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
