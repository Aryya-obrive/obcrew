import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/entities/notification_models.dart';
import '../../domain/repositories/notification_repository.dart';

class MockNotificationRepository implements NotificationRepository {
  final List<AppNotification> _notifications = [
    const AppNotification(
      id: 'notif-1',
      title: 'Incentive Achieved!',
      description: 'You earned ₹ 250 for completing 5 Trips this week',
      timeAgo: '2h ago',
      category: NotificationCategory.offers,
      type: NotificationType.incentive,
      isRead: false,
      deepLink: 'incentives',
      customIcon: Icons.card_giftcard_rounded,
    ),
    const AppNotification(
      id: 'notif-2',
      title: 'Service Area Update',
      description: 'New areas now available in Bangalore',
      timeAgo: '3h ago',
      category: NotificationCategory.updates,
      type: NotificationType.serviceArea,
      isRead: false,
      deepLink: 'service_area',
      customIcon: Icons.location_on_outlined,
    ),
    const AppNotification(
      id: 'notif-3',
      title: 'Special Offer',
      description: 'Get 10% extra on your next 5 trips',
      timeAgo: '1 day ago',
      category: NotificationCategory.offers,
      type: NotificationType.specialOffer,
      isRead: false,
      customIcon: Icons.local_offer_outlined,
    ),
    const AppNotification(
      id: 'notif-4',
      title: 'Help Center',
      description: 'Find quick answers to your queries',
      timeAgo: '2h ago',
      category: NotificationCategory.updates,
      type: NotificationType.helpCenter,
      isRead: true,
      customIcon: Icons.help_outline_rounded,
    ),
    const AppNotification(
      id: 'notif-5',
      title: 'New Feature',
      description: 'Real-time navigation is now available.',
      timeAgo: '2h ago',
      category: NotificationCategory.updates,
      type: NotificationType.newFeature,
      isRead: true,
      customIcon: Icons.navigation_outlined,
    ),
    const AppNotification(
      id: 'notif-6',
      title: 'Rating Received',
      description: 'You got a 4.8 rating. Keep going!',
      timeAgo: '5h ago',
      category: NotificationCategory.updates,
      type: NotificationType.rating,
      isRead: true,
      customIcon: Icons.star_border_rounded,
    ),
    const AppNotification(
      id: 'notif-7',
      title: 'Weekend Rush Bonus',
      description: 'Unlock ₹ 500 bonus by completing 8 peak hour trips.',
      timeAgo: '1 day ago',
      category: NotificationCategory.offers,
      type: NotificationType.incentive,
      isRead: true,
      deepLink: 'incentives',
      customIcon: Icons.card_giftcard_rounded,
    ),
    const AppNotification(
      id: 'notif-8',
      title: 'Airport Demand Surge',
      description: 'High ride request volume detected near Kempegowda Airport.',
      timeAgo: '1 day ago',
      category: NotificationCategory.updates,
      type: NotificationType.serviceArea,
      isRead: true,
      deepLink: 'service_area',
      customIcon: Icons.flight_takeoff_rounded,
    ),
    const AppNotification(
      id: 'notif-9',
      title: 'Fuel Cashback Offer',
      description: 'Get ₹ 150 cashback on partner fuel stations today.',
      timeAgo: '2 days ago',
      category: NotificationCategory.offers,
      type: NotificationType.specialOffer,
      isRead: true,
      customIcon: Icons.local_gas_station_rounded,
    ),
    const AppNotification(
      id: 'notif-10',
      title: 'Documents Approved',
      description: 'Your vehicle commercial permit has been verified successfully.',
      timeAgo: '3 days ago',
      category: NotificationCategory.updates,
      type: NotificationType.system,
      isRead: true,
      customIcon: Icons.verified_user_outlined,
    ),
    const AppNotification(
      id: 'notif-11',
      title: 'Weekly Payout Processed',
      description: '₹ 8,450.00 transferred directly to your registered bank account.',
      timeAgo: '4 days ago',
      category: NotificationCategory.offers,
      type: NotificationType.incentive,
      isRead: true,
      customIcon: Icons.account_balance_wallet_outlined,
    ),
    const AppNotification(
      id: 'notif-12',
      title: 'System Maintenance Notice',
      description: 'Brief routine maintenance scheduled for Tuesday 02:00 AM IST.',
      timeAgo: '5 days ago',
      category: NotificationCategory.updates,
      type: NotificationType.system,
      isRead: true,
      customIcon: Icons.info_outline_rounded,
    ),
  ];

  final StreamController<List<AppNotification>> _controller =
      StreamController<List<AppNotification>>.broadcast();

  @override
  Future<List<AppNotification>> getNotifications({
    NotificationCategory category = NotificationCategory.all,
  }) async {
    if (category == NotificationCategory.all) {
      return List.unmodifiable(_notifications);
    }
    return _notifications.where((n) => n.category == category).toList();
  }

  @override
  Future<int> getUnreadCount() async {
    return _notifications.where((n) => !n.isRead).length;
  }

  @override
  Future<void> markAsRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      _controller.add(List.unmodifiable(_notifications));
    }
  }

  @override
  Future<void> markAllAsRead() async {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    _controller.add(List.unmodifiable(_notifications));
  }

  @override
  Future<bool> registerDeviceToken({
    required String fcmToken,
    required String platform,
  }) async =>
      true;

  @override
  Future<bool> sendTestNotification({
    String title = 'Test',
    String message = 'Ping',
  }) async =>
      true;

  @override
  Stream<List<AppNotification>> watchNotifications() {
    return _controller.stream;
  }
}

