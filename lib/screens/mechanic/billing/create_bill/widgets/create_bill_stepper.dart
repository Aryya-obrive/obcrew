import 'package:flutter/material.dart';

class CreateBillStepper extends StatelessWidget {
  final int currentStep;
  final ValueChanged<int>? onStepTapped;

  const CreateBillStepper({
    super.key,
    required this.currentStep,
    this.onStepTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              _buildStepCircle(
                stepIndex: 0,
                label: '1',
                isActive: currentStep >= 0,
                isCompleted: currentStep > 0,
              ),
              Expanded(
                child: Container(
                  height: 2.5,
                  color: currentStep >= 1
                      ? const Color(0xFF2A2720)
                      : const Color(0x38839D92),
                ),
              ),
              _buildStepCircle(
                stepIndex: 1,
                label: '2',
                isActive: currentStep >= 1,
                isCompleted: currentStep > 1,
              ),
              Expanded(
                child: Container(
                  height: 2.5,
                  color: currentStep >= 2
                      ? const Color(0xFF2A2720)
                      : const Color(0x38839D92),
                ),
              ),
              _buildStepCircle(
                stepIndex: 2,
                label: '3',
                isActive: currentStep >= 2,
                isCompleted: false,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStepLabel('Customer & Vehicle', 0),
              _buildStepLabel('Services & Parts', 1),
              _buildStepLabel('Review & Create', 2),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepCircle({
    required int stepIndex,
    required String label,
    required bool isActive,
    required bool isCompleted,
  }) {
    final isCurrent = currentStep == stepIndex;
    final bgColor = isCurrent || isCompleted
        ? const Color(0xFF2A2720)
        : const Color(0x38839D92);
    final textColor = isCurrent || isCompleted
        ? Colors.white
        : const Color(0xFF78857F);

    return GestureDetector(
      onTap: () {
        if (onStepTapped != null) {
          onStepTapped!(stepIndex);
        }
      },
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildStepLabel(String text, int stepIndex) {
    final isCurrent = currentStep == stepIndex;
    return Expanded(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'HelveticaNeue',
          fontSize: 9.5,
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
          color: isCurrent
              ? const Color(0xFF2A2720)
              : const Color(0xFF78857F),
        ),
      ),
    );
  }
}

