import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/data/repositories/mock_notification_repository.dart';
import 'package:obcrew_app/domain/entities/notification_models.dart';

void main() {
  group('Notification Domain & Mock Repository Unit Tests', () {
    test('MockNotificationRepository returns full list of notifications', () async {
      final repo = MockNotificationRepository();
      final all = await repo.getNotifications(category: NotificationCategory.all);
      expect(all.length, 12);

      final updates =
          await repo.getNotifications(category: NotificationCategory.updates);
      expect(updates.isNotEmpty, true);
      expect(updates.every((n) => n.category == NotificationCategory.updates), true);

      final offers =
          await repo.getNotifications(category: NotificationCategory.offers);
      expect(offers.isNotEmpty, true);
      expect(offers.every((n) => n.category == NotificationCategory.offers), true);
    });

    test('Marking single and all notifications as read updates isRead flag', () async {
      final repo = MockNotificationRepository();
      await repo.markAsRead('notif-1');
      var list = await repo.getNotifications();
      expect(list.firstWhere((n) => n.id == 'notif-1').isRead, true);

      await repo.markAllAsRead();
      list = await repo.getNotifications();
      expect(list.every((n) => n.isRead), true);
    });
  });
}
