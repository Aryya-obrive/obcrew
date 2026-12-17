import 'package:flutter/material.dart';

class ServiceStatusStepper extends StatelessWidget {
  final int currentStep; // 0: Request Received, 1: Service In Progress, 2: Ready Soon
  final List<String> steps;

  const ServiceStatusStepper({
    super.key,
    required this.currentStep,
    this.steps = const [
      'Request Received',
      'Service In Progress',
      'Ready Soon',
    ],
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Stepper Nodes and Connecting Lines Row
        Row(
          children: List.generate(steps.length * 2 - 1, (index) {
            if (index.isOdd) {
              // Line divider
              final stepIndex = index ~/ 2;
              final isLineFilled = stepIndex < currentStep;
              return Expanded(
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: isLineFilled
                        ? const Color(0xFF2A2720)
                        : const Color(0x38839D92),
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              );
            } else {
              // Node circle
              final stepIndex = index ~/ 2;
              final isCompleted = stepIndex < currentStep;
              final isActive = stepIndex == currentStep;

              return Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted || isActive
                      ? const Color(0xFF2A2720)
                      : Colors.white,
                  border: Border.all(
                    color: isCompleted || isActive
                        ? const Color(0xFF2A2720)
                        : const Color(0xFFA3B197),
                    width: 2,
                  ),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: const Color(0xFF2A2720).withValues(alpha: 0.35),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: isCompleted
                      ? const Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: Colors.white,
                        )
                      : isActive
                          ? Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                            )
                          : Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFA3B197),
                              ),
                            ),
                ),
              );
            }
          }),
        ),
        const SizedBox(height: 8),

        // Step Label Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(steps.length, (index) {
            final isCompleted = index < currentStep;
            final isActive = index == currentStep;

            TextAlign align = TextAlign.center;
            if (index == 0) align = TextAlign.start;
            if (index == steps.length - 1) align = TextAlign.end;

            return Expanded(
              child: Text(
                steps[index],
                textAlign: align,
                style: TextStyle(
                  fontFamily: 'HelveticaNeue',
                  fontSize: 10.5,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                  color: isCompleted || isActive
                      ? const Color(0xFF2A2720)
                      : const Color(0xFF78857F),
                  height: 1.25,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

