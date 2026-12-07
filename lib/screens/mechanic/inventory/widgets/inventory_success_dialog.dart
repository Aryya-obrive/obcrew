import 'package:flutter/material.dart';

void showInventorySuccessDialog(
  BuildContext context, {
  required String requestId,
  required int itemCount,
}) {
  showDialog(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x241A817F),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Success Icon Circle
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFF0FDF4),
                ),
                child: Center(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF1A817F),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Title
              const Text(
                'Inventory Request\nSubmitted!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A817F),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),

              // Subtitle
              Text(
                'Your request for $itemCount spare ${itemCount == 1 ? 'part' : 'parts'} has been confirmed and forwarded to the central logistics hub.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 10,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              // Reference Container
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBFDFB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2EFEA)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Request ID',
                          style: TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 9.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          requestId,
                          style: const TextStyle(
                            fontFamily: 'Microgramma',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A817F),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 14, color: Color(0xFFE2EFEA)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text(
                          'Estimated Dispatch',
                          style: TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 9.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          'Within 2 Hours',
                          style: TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A817F),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Button
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A817F),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

