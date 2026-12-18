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
    final isUnread = !notification.isRead;
    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: const [0.0, 0.52, 1.0],
              colors: [
                Colors.white.withValues(alpha: isUnread ? 0.90 : 0.76),
                Colors.white.withValues(alpha: isUnread ? 0.74 : 0.60),
                const Color(0xFFEAF2EF).withValues(
                  alpha: isUnread ? 0.84 : 0.68,
                ),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: isUnread ? 0.96 : 0.82),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2A2720).withValues(
                  alpha: isUnread ? 0.07 : 0.035,
                ),
                blurRadius: isUnread ? 14 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Frosted Glass Icon Orb
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isUnread
                        ? [
                            const Color(0xFFD5E24A).withValues(alpha: 0.95),
                            const Color(0xFFD5E24A).withValues(alpha: 0.75),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.85),
                            const Color(0x38839D92),
                          ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.90),
                    width: 1.0,
                  ),
                ),
                child: Icon(
                  notification.customIcon ??
                      Icons.notifications_active_outlined,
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
                              color: Color(0xFF263431),
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          notification.timeAgo,
                          style: const TextStyle(
                            fontFamily: 'HelveticaNeue',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF78857F),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.description,
                      style: TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 12,
                        color: const Color(0xFF263431).withValues(alpha: 0.76),
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),

              if (isUnread) ...[
                const SizedBox(width: 8),
                Container(
                  margin: const EdgeInsets.only(top: 5),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5E24A),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF2A2720),
                      width: 1.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

