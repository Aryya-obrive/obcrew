import 'package:flutter/material.dart';

/// Shows an interactive bottom sheet for cancelling an unstarted booking.
/// Returns the selected or entered cancellation reason, or null if dismissed.
Future<String?> showBookingCancelBottomSheet(
  BuildContext context, {
  required String bookingCode,
  String? bookingId,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _BookingCancelSheet(bookingCode: bookingCode),
  );
}

class _BookingCancelSheet extends StatefulWidget {
  final String bookingCode;

  const _BookingCancelSheet({required this.bookingCode});

  @override
  State<_BookingCancelSheet> createState() => _BookingCancelSheetState();
}

class _BookingCancelSheetState extends State<_BookingCancelSheet> {
  static const List<String> _commonReasons = [
    'Customer unreachable / phone switched off',
    'Customer cancelled verbally',
    'Vehicle breakdown / flat tire',
    'Location inaccessible or road blocked',
    'Other reason',
  ];

  String _selectedReason = _commonReasons.first;
  final TextEditingController _customReasonController = TextEditingController();

  @override
  void dispose() {
    _customReasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: bottomInset + 20,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4EBE4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title & Close Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Cancel Booking (${widget.bookingCode})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Color(0xFF64748B), size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
          const SizedBox(height: 10),

          // Caution Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFDC2626), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cancelling an accepted request may affect your partner acceptance score.',
                    style: TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 9.5,
                      color: Color(0xFF991B1B),
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'Select Reason for Cancellation',
            style: TextStyle(
              fontFamily: 'Microgramma',
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),

          // Reason Options
          ..._commonReasons.map((reason) {
            final isSelected = _selectedReason == reason;
            return InkWell(
              onTap: () => setState(() => _selectedReason = reason),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFDC2626)
                              : const Color(0xFFCBD5E1),
                          width: isSelected ? 6 : 1.5,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        reason,
                        style: TextStyle(
                          fontFamily: 'Michroma',
                          fontSize: 10,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? const Color(0xFF1E293B)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          // Custom Reason Input if "Other reason" is selected
          if (_selectedReason == 'Other reason') ...[
            const SizedBox(height: 6),
            TextField(
              controller: _customReasonController,
              autofocus: true,
              maxLines: 2,
              style: const TextStyle(fontFamily: 'Michroma', fontSize: 11),
              decoration: InputDecoration(
                hintText: 'Please specify the exact reason...',
                hintStyle:
                    const TextStyle(fontFamily: 'Michroma', fontSize: 10),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFD4EBE4)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: Color(0xFFDC2626), width: 1.5),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),

          // Bottom CTA Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF64748B)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text(
                    'KEEP JOB',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final finalReason = _selectedReason == 'Other reason' &&
                            _customReasonController.text.trim().isNotEmpty
                        ? _customReasonController.text.trim()
                        : _selectedReason;
                    Navigator.pop(context, finalReason);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    elevation: 0,
                  ),
                  child: const Text(
                    'CONFIRM CANCEL',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
        ),
      ),
    );
  }
}
