import 'package:flutter/material.dart';
import '../../../../domain/entities/mechanic/mechanic_service_item.dart';

void showServiceTrackModal(BuildContext context, MechanicServiceItem service) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Color(0x201A817F),
              blurRadius: 18,
              offset: Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2EFEA),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.id,
                        style: const TextStyle(
                          fontFamily: 'Microgramma',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A817F),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        service.title,
                        style: const TextStyle(
                          fontFamily: 'Microgramma',
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1A817F),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFB9F1DC)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1A817F),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          service.status.label,
                          style: const TextStyle(
                            fontFamily: 'Michroma',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A817F),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Vehicle & Estimate Info Box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBFDFB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2EFEA)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F5F1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.directions_car_rounded,
                        color: Color(0xFF1A817F),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${service.vehicleName} • ${service.vehiclePlate}',
                            style: const TextStyle(
                              fontFamily: 'Microgramma',
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A817F),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Estimated Delivery: ${service.estimatedCompletion}',
                            style: const TextStyle(
                              fontFamily: 'Michroma',
                              fontSize: 9,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Timeline Milestones
              const Text(
                'Live Tracking Milestones',
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A817F),
                ),
              ),
              const SizedBox(height: 12),

              _buildMilestoneRow(
                isCompleted: true,
                title: 'Service Request Created',
                subtitle: 'Assigned to your bay at 10:15 AM',
                isLast: false,
              ),
              _buildMilestoneRow(
                isCompleted: true,
                title: 'Vehicle Received at Workshop',
                subtitle: 'Physical inspection completed at 10:45 AM',
                isLast: false,
              ),
              _buildMilestoneRow(
                isCompleted: service.currentStepIndex >= 1,
                isActive: service.currentStepIndex == 1,
                title: 'Active Service & Diagnostics',
                subtitle: 'Technician currently performing repairs',
                isLast: false,
              ),
              _buildMilestoneRow(
                isCompleted: service.currentStepIndex >= 2,
                title: 'Final Quality Check & Ready',
                subtitle: 'Wash and road test pending',
                isLast: true,
              ),

              const SizedBox(height: 20),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1A817F),
                        side: const BorderSide(color: Color(0xFF1A817F), width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(
                          fontFamily: 'Microgramma',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Calling customer ${service.customerName}...'),
                            backgroundColor: const Color(0xFF1A817F),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A817F),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: const Text(
                        'Contact Customer',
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
      );
    },
  );
}

Widget _buildMilestoneRow({
  required bool isCompleted,
  bool isActive = false,
  required String title,
  required String subtitle,
  required bool isLast,
}) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted || isActive
                  ? const Color(0xFF1A817F)
                  : Colors.white,
              border: Border.all(
                color: isCompleted || isActive
                    ? const Color(0xFF1A817F)
                    : const Color(0xFFCBD5E1),
                width: 2,
              ),
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(
                      Icons.check_rounded,
                      size: 12,
                      color: Colors.white,
                    )
                  : isActive
                      ? Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                        )
                      : null,
            ),
          ),
          if (!isLast)
            Container(
              width: 2,
              height: 36,
              color: isCompleted
                  ? const Color(0xFF1A817F)
                  : const Color(0xFFE2EFEA),
            ),
        ],
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Microgramma',
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isCompleted || isActive
                      ? const Color(0xFF1A817F)
                      : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Michroma',
                  fontSize: 9,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

