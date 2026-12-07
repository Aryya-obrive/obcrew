import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../domain/entities/booking_models.dart';
import '../../../../providers/booking_provider.dart';

/// Shows customer intake contact details for an accepted mechanic request.
/// Opens immediately (0ms latency), rendering initial customer details from
/// the active booking card while asynchronously fetching backend intake verification.
Future<void> showMechanicContactBottomSheet(
  BuildContext context, {
  required String bookingId,
  required WidgetRef ref,
  BookingCustomer? initialCustomer,
  String? bookingCode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _MechanicContactSheet(
      bookingId: bookingId,
      initialCustomer: initialCustomer,
      bookingCode: bookingCode,
    ),
  );
}

class _MechanicContactSheet extends ConsumerStatefulWidget {
  final String bookingId;
  final BookingCustomer? initialCustomer;
  final String? bookingCode;

  const _MechanicContactSheet({
    required this.bookingId,
    this.initialCustomer,
    this.bookingCode,
  });

  @override
  ConsumerState<_MechanicContactSheet> createState() => _MechanicContactSheetState();
}

class _MechanicContactSheetState extends ConsumerState<_MechanicContactSheet> {
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(activeBookingProvider).customerContact;
    if (existing == null || (widget.bookingCode != null && existing.bookingCode != widget.bookingCode)) {
      _loadContact();
    }
  }

  Future<void> _loadContact() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final contact = await ref
        .read(activeBookingProvider.notifier)
        .fetchCustomerContact(widget.bookingId);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (contact == null && widget.initialCustomer == null) {
        _errorMessage = ref.read(activeBookingProvider).errorMessage ??
            'Could not retrieve customer contact information.';
      }
    });
  }

  Future<void> _makePhoneCall(BuildContext context, String phoneNumber) async {
    final uri = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot launch phone dialer for $phoneNumber'),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Phone number $text copied to clipboard.'),
        backgroundColor: const Color(0xFF1A817F),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeState = ref.watch(activeBookingProvider);
    final contact = activeState.customerContact;

    // Resolve name, phone, and booking code from fetched contact or fallback initialCustomer
    final customerName = contact?.customerName ??
        widget.initialCustomer?.fullName ??
        'Customer';
    final customerPhone = contact?.customerPhone ??
        widget.initialCustomer?.phoneNumber ??
        '';
    final bookingCode = contact?.bookingCode ??
        widget.bookingCode ??
        activeState.booking?.shortId ??
        'BOOKING';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Customer Contact',
                      style: TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A817F),
                        letterSpacing: 0.3,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Direct customer phone & intake details',
                      style: TextStyle(
                        fontFamily: 'Michroma',
                        fontSize: 9.5,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F5F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFB4E3DA)),
                  ),
                  child: Text(
                    bookingCode.isNotEmpty ? bookingCode : 'BOOKING',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A817F),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Error State
          if (_errorMessage != null && customerPhone.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontFamily: 'Michroma',
                        fontSize: 10,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadContact,
                    child: const Text('RETRY', style: TextStyle(fontFamily: 'Microgramma', fontSize: 10.5, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ] else ...[
            // Customer Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FFFD),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFD4EFE8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: Color(0xFF1A817F),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customerName,
                              style: const TextStyle(
                                fontFamily: 'Microgramma',
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              customerPhone.isNotEmpty
                                  ? customerPhone
                                  : (_isLoading ? 'Fetching verified phone...' : 'Phone number unavailable'),
                              style: TextStyle(
                                fontFamily: 'Michroma',
                                fontSize: 11.5,
                                color: customerPhone.isNotEmpty ? const Color(0xFF1A817F) : Colors.grey.shade500,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_isLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1A817F)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFE2EFEA)),
                  const SizedBox(height: 14),

                  // Call and Copy Action Buttons
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton.icon(
                          onPressed: customerPhone.isNotEmpty
                              ? () => _makePhoneCall(context, customerPhone)
                              : null,
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: const Text(
                            'CALL CUSTOMER',
                            style: TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A817F),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: customerPhone.isNotEmpty
                              ? () => _copyToClipboard(context, customerPhone)
                              : null,
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text(
                            'COPY',
                            style: TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF475569),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Security Notice
          Row(
            children: [
              const Icon(Icons.security_rounded, size: 16, color: Color(0xFF94A3B8)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Customer phone is authorized for on-site navigation and breakdown coordination only.',
                  style: TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 8.5,
                    color: Colors.grey.shade600,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Close button
          SizedBox(
            width: double.infinity,
            height: 44,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Close',
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
