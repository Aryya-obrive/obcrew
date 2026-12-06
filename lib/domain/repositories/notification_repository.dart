import '../entities/notification_models.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> getNotifications({
    NotificationCategory category = NotificationCategory.all,
  });
  Future<int> getUnreadCount();
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<bool> registerDeviceToken({
    required String fcmToken,
    required String platform,
  });
  Future<bool> sendTestNotification({
    String title = 'Test',
    String message = 'Ping',
  });
  Stream<List<AppNotification>> watchNotifications();
}
