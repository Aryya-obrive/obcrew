import 'package:flutter/material.dart';

class QuantityStepper extends StatelessWidget {
  final int value;
  final int minValue;
  final int maxValue;
  final ValueChanged<int> onChanged;

  const QuantityStepper({
    super.key,
    required this.value,
    this.minValue = 1,
    this.maxValue = 99,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFA3B197), width: 1.1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: value > minValue ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove, size: 16),
            color: value > minValue
                ? const Color(0xFF2A2720)
                : const Color(0xFFA3B197),
            splashRadius: 20,
          ),
          Text(
            '$value',
            style: const TextStyle(
              fontFamily: 'HelveticaNeue',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2A2720),
            ),
          ),
          IconButton(
            onPressed: value < maxValue ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add, size: 16),
            color: value < maxValue
                ? const Color(0xFF2A2720)
                : const Color(0xFFA3B197),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }
}

