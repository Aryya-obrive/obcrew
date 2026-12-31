import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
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
          decoration: AppColors.neumorphicDecoration(
            radius: 12,
            selected: isUnread,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Borderless Flat Icon Badge
              Container(
                width: 40,
                height: 40,
                decoration: AppColors.flatIconBadgeDecoration(
                  color: isUnread
                      ? AppColors.brandPrimary.withValues(alpha: 0.25)
                      : AppColors.formCard,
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

