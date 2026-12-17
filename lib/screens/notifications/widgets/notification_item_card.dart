import 'package:flutter/material.dart';
import '../../../domain/entities/notification_models.dart';

class NotificationItemCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback? onTap;

  const NotificationItemCard({
    super.key,
    required this.notification,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: notification.isRead
                ? const Color(0x38839D92)
                : const Color(0xFF2A2720).withValues(alpha: 0.35),
            width: notification.isRead ? 1.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2A2720).withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Mint Circle with Teal Icon
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0x38839D92),
                shape: BoxShape.circle,
              ),
              child: Icon(
                notification.customIcon ?? Icons.notifications_active_outlined,
                size: 20,
                color: const Color(0xFF2A2720),
              ),
            ),
            const SizedBox(width: 12),

            // Middle Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2A2720),
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        notification.timeAgo,
                        style: const TextStyle(
                          fontFamily: 'HelveticaNeue',
                          fontSize: 10,
                          color: Color(0xFF78857F),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notification.description,
                    style: const TextStyle(
                      fontFamily: 'HelveticaNeue',
                      fontSize: 10.5,
                      color: Color(0xFF78857F),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),

            if (!notification.isRead) ...[
              const SizedBox(width: 8),
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF2A2720),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

