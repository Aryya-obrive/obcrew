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
                color: Color(0x242A2720),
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
                      color: Color(0xFF2A2720),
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
                  fontFamily: 'HelveticaNeue',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2A2720),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),

              // Subtitle
              Text(
                'Your request for $itemCount spare ${itemCount == 1 ? 'part' : 'parts'} has been confirmed and forwarded to the central logistics hub.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 11,
                  color: Color(0xFF78857F),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              // Reference Container
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFD0DDD4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x38839D92)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Request ID',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10.5,
                            color: Color(0xFF78857F),
                          ),
                        ),
                        Text(
                          requestId,
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 14, color: Color(0x38839D92)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text(
                          'Estimated Dispatch',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10.5,
                            color: Color(0xFF78857F),
                          ),
                        ),
                        Text(
                          'Within 2 Hours',
                          style: TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2A2720),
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
                    backgroundColor: const Color(0xFFD5E24A),
                    foregroundColor: const Color(0xFF2A2720),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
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

