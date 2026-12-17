import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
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
  return showLiquidGlassBottomSheet<void>(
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
      if (contact == null) {
        final err = ref.read(activeBookingProvider).errorMessage;
        if (err != null && err.isNotEmpty) {
          _errorMessage = err;
        } else if (widget.initialCustomer == null) {
          _errorMessage = 'Could not retrieve customer contact information.';
        }
      }
    });
  }

  Future<void> _makePhoneCall(BuildContext context, String phoneNumber) async {
    final sanitized = phoneNumber.trim();
    if (sanitized.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Phone number unavailable'),
            backgroundColor: const Color(0xFFD94B45),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
      return;
    }
    final uri = Uri.parse('tel:$sanitized');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot launch phone dialer for $phoneNumber'),
            backgroundColor: const Color(0xFFD94B45),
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
        backgroundColor: const Color(0xFF2A2720),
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
    final contactPhone = contact?.customerPhone.trim() ?? '';
    final fallbackPhone = widget.initialCustomer?.phoneNumber?.trim() ?? '';
    final customerPhone = contactPhone.isNotEmpty ? contactPhone : fallbackPhone;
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
                color: const Color(0xFFA3B197),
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
                        fontFamily: 'HelveticaNeue',
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                        letterSpacing: 0.3,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Direct customer phone & intake details',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        color: Color(0xFF78857F),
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
                    color: const Color(0x38839D92),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFB4E3DA)),
                  ),
                  child: Text(
                    bookingCode.isNotEmpty ? bookingCode : 'BOOKING',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF263431),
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
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFD94B45), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 11,
                        color: Color(0xFFD94B45),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadContact,
                    child: const Text('RETRY', style: TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11.5, fontWeight: FontWeight.w600)),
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
                color: const Color(0x38839D92),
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
                          color: Color(0xFF2A2720),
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
                                fontFamily: 'HelveticaNeue',
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2A2720),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              customerPhone.isNotEmpty
                                  ? customerPhone
                                  : (_isLoading ? 'Fetching verified phone...' : 'Phone number unavailable'),
                              style: TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 12.5,
                                color: customerPhone.isNotEmpty ? const Color(0xFF2A2720) : Colors.grey.shade500,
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
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2A2720)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0x38839D92)),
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
                              fontFamily: 'HelveticaNeue',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD5E24A),
                            foregroundColor: const Color(0xFF2A2720),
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
                              fontFamily: 'HelveticaNeue',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF78857F),
                            side: const BorderSide(color: Color(0xFFA3B197)),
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
              const Icon(Icons.security_rounded, size: 16, color: Color(0xFF78857F)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Customer phone is authorized for on-site navigation and breakdown coordination only.',
                  style: TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 9.5,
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
                  fontFamily: 'HelveticaNeue',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF78857F),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
