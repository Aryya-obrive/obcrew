import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obcrew_app/data/repositories/mock_notification_repository.dart';
import 'package:obcrew_app/domain/entities/notification_models.dart';
import 'package:obcrew_app/screens/notifications/notifications_screen.dart';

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

  group('NotificationsScreen Widget Tests', () {
    testWidgets('renders top bar, filter tabs, and notification cards',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: NotificationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Top title
      expect(find.text('Notification'), findsOneWidget);

      // Tabs
      expect(find.text('All (12)'), findsOneWidget);
      expect(find.text('Updates'), findsOneWidget);
      expect(find.text('Offers'), findsOneWidget);

      // Key cards from Figma
      expect(find.text('Incentive Achieved!'), findsOneWidget);
      expect(find.text('Service Area Update'), findsOneWidget);
      expect(find.text('Special Offer'), findsOneWidget);

      // Filter to Updates tab
      await tester.tap(find.text('Updates'));
      await tester.pumpAndSettle();

      expect(find.text('Service Area Update'), findsOneWidget);
      expect(find.text('Help Center'), findsOneWidget);

      // Filter to Offers tab
      await tester.tap(find.text('Offers'));
      await tester.pumpAndSettle();

      expect(find.text('Incentive Achieved!'), findsOneWidget);
      expect(find.text('Special Offer'), findsOneWidget);
    });
  });
}
