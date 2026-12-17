import 'package:flutter/material.dart';
import '../../../domain/entities/incentive_models.dart';

class IncentiveHistoryTab extends StatelessWidget {
  final List<IncentiveHistoryItem> items;

  const IncentiveHistoryTab({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: const [
            Icon(Icons.history_rounded, size: 36, color: Color(0xFF78857F)),
            SizedBox(height: 12),
            Text(
              'No incentive history yet',
              style: TextStyle(
                fontFamily: 'HelveticaNeue',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF78857F),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: items.map((item) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0x38839D92),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2A2720).withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0x38839D92),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline_rounded,
                  color: Color(0xFF2A2720),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.date,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10,
                        color: Color(0xFF78857F),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.formattedAmount,
                  style: const TextStyle(
                    fontFamily: 'HelveticaNeue',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF23865A),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

