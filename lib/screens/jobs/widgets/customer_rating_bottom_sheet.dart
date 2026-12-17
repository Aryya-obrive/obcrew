import 'package:flutter/material.dart';
import 'package:obcrew_app/core/widgets/liquid_glass_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/booking_models.dart';
import '../../../../providers/booking_provider.dart';

/// Interactive modal sheet to submit a customer behavior rating (POST /bookings/:id/crew-rate).
Future<bool> showCustomerRatingBottomSheet(
  BuildContext context, {
  required String bookingId,
  required String bookingCode,
  String? customerName,
}) async {
  final result = await showLiquidGlassBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _CustomerRatingSheet(
      bookingId: bookingId,
      bookingCode: bookingCode,
      customerName: customerName,
    ),
  );
  return result ?? false;
}

class _CustomerRatingSheet extends ConsumerStatefulWidget {
  final String bookingId;
  final String bookingCode;
  final String? customerName;

  const _CustomerRatingSheet({
    required this.bookingId,
    required this.bookingCode,
    this.customerName,
  });

  @override
  ConsumerState<_CustomerRatingSheet> createState() =>
      _CustomerRatingSheetState();
}

class _CustomerRatingSheetState extends ConsumerState<_CustomerRatingSheet> {
  int _score = 5;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;

  static const List<String> _quickChips = [
    'Polite & respectful',
    'Ready on time',
    'Clear pickup spot',
    'Patient',
    'Responsive on call',
  ];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _getScoreLabel(int score) {
    switch (score) {
      case 5:
        return 'Excellent Customer 🌟';
      case 4:
        return 'Good Experience 👍';
      case 3:
        return 'Average / Normal 👌';
      case 2:
        return 'Disappointing 👎';
      case 1:
        return 'Very Poor ⚠️';
      default:
        return '';
    }
  }

  Future<void> _submitRating() async {
    setState(() => _isSubmitting = true);
    try {
      final result =
          await ref.read(activeBookingProvider.notifier).rateCustomer(
                widget.bookingId,
                score: _score,
                comment: _commentController.text.trim().isNotEmpty
                    ? _commentController.text.trim()
                    : null,
              );
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result?.message ?? 'Customer rating submitted! Thank you.',
              style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 11.5),
            ),
            backgroundColor: const Color(0xFF2A2720),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } on BookingException catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFD94B45),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit rating: $e'),
            backgroundColor: const Color(0xFFD94B45),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final name = widget.customerName ?? 'Customer';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: bottomInset + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Drag Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFA3B197),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Rate $name (${widget.bookingCode})',
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2A2720),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: Color(0xFF78857F), size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 8),

          const Text(
            'How was your experience with this customer?',
            style: TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 11,
              color: Color(0xFF78857F),
            ),
          ),
          const SizedBox(height: 16),

          // 5-Star Row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starIndex = index + 1;
              final isFilled = starIndex <= _score;
              return GestureDetector(
                onTap: () => setState(() => _score = starIndex),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 38,
                    color: isFilled
                        ? const Color(0xFFE99A35)
                        : const Color(0xFFA3B197),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),

          // Score Verbal Tag
          Text(
            _getScoreLabel(_score),
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          const SizedBox(height: 16),

          // Quick Tag Chips
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _quickChips.map((chip) {
                final isSelected = _commentController.text.contains(chip);
                return ActionChip(
                  label: Text(
                    chip,
                    style: TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF2A2720),
                    ),
                  ),
                  backgroundColor: isSelected
                      ? const Color(0xFF2A2720)
                      : const Color(0x38839D92),
                  side: BorderSide(
                    color: isSelected
                        ? const Color(0xFF2A2720)
                        : const Color(0xFFA3B197),
                  ),
                  onPressed: () {
                    setState(() {
                      if (isSelected) {
                        _commentController.text = _commentController.text
                            .replaceAll(chip, '')
                            .replaceAll('  ', ' ')
                            .trim();
                      } else {
                        final current = _commentController.text.trim();
                        _commentController.text =
                            current.isEmpty ? chip : '$current, $chip';
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Feedback Input
          TextField(
            controller: _commentController,
            maxLines: 2,
            style: const TextStyle(fontFamily: 'HelveticaNeue', fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Additional feedback (optional)...',
              hintStyle: const TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 11,
                color: Color(0xFF78857F),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFA3B197)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF2A2720), width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitRating,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD5E24A),
                foregroundColor: const Color(0xFF2A2720),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF2A2720),
                      ),
                    )
                  : const Text(
                      'SUBMIT RATING',
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
