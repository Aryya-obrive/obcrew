import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../providers/billing_provider.dart';

class Step3ReviewPlaceholderView extends ConsumerWidget {
  final VoidCallback onBackToStep2;

  const Step3ReviewPlaceholderView({
    super.key,
    required this.onBackToStep2,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(billDraftProvider);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step 3 Header Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1A817F),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.receipt_long_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Bill Summary',
                      style: TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Customer: ${draft.customer?.name ?? 'Nikhil Pathak'} (${draft.customer?.phoneNumber ?? ''})',
                  style: const TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    color: Color(0xFFD1FAE5),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Vehicle: ${draft.vehicle.vehicleNumber} • ${draft.vehicle.brand ?? ''} ${draft.vehicle.model ?? ''}',
                  style: const TextStyle(
                    fontFamily: 'Michroma',
                    fontSize: 9.5,
                    color: Color(0xFFD1FAE5),
                  ),
                ),
                const Divider(height: 20, color: Colors.white24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Grand Total:',
                      style: TextStyle(
                        fontFamily: 'Michroma',
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '₹ ${draft.grandTotal.round()}.00',
                      style: const TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Selected Services List
          if (draft.selectedServices.isNotEmpty) ...[
            const Text(
              'Selected Services',
              style: TextStyle(
                fontFamily: 'Microgramma',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1A817F),
              ),
            ),
            const SizedBox(height: 8),
            ...draft.selectedServices.map((it) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2EFEA)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.name,
                            style: const TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A817F),
                            ),
                          ),
                          Text(
                            'Qty: ${it.quantity} • Disc: ${it.discountPercent.toInt()}%',
                            style: const TextStyle(
                              fontFamily: 'Michroma',
                              fontSize: 8.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      it.formattedNetTotal,
                      style: const TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A817F),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
          ],

          // Selected Parts List
          if (draft.selectedParts.isNotEmpty) ...[
            const Text(
              'Selected Parts & Products',
              style: TextStyle(
                fontFamily: 'Microgramma',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1A817F),
              ),
            ),
            const SizedBox(height: 8),
            ...draft.selectedParts.map((it) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2EFEA)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.name,
                            style: const TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A817F),
                            ),
                          ),
                          Text(
                            'Brand: ${it.brand ?? 'Castrol'} • Qty: ${it.quantity} • Disc: ${it.discountPercent.toInt()}%',
                            style: const TextStyle(
                              fontFamily: 'Michroma',
                              fontSize: 8.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      it.formattedNetTotal,
                      style: const TextStyle(
                        fontFamily: 'Microgramma',
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A817F),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 16),
          ],

          // Pluggable upcoming notice card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFDCFCE7)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, color: Color(0xFF1A817F), size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Step 3 ready for the next 5 design screens (Review, Tax/GST, Customer Signature & Payment).',
                    style: TextStyle(
                      fontFamily: 'Michroma',
                      fontSize: 9,
                      color: Color(0xFF1A817F),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Actions Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onBackToStep2,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Back to Items',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Bill created successfully! Ready for final review screens.'),
                        backgroundColor: Color(0xFF1A817F),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: const Color(0xFF1A817F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Create Bill',
                    style: TextStyle(
                      fontFamily: 'Microgramma',
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

