import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/http_notification_repository.dart';
import '../domain/entities/notification_models.dart';
import '../domain/repositories/notification_repository.dart';
import 'auth_provider.dart';

/// Dependency injection provider for [NotificationRepository].
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return HttpNotificationRepository(authRepository: authRepo);
});

class NotificationSelectedTabNotifier extends Notifier<NotificationCategory> {
  @override
  NotificationCategory build() => NotificationCategory.all;

  void selectTab(NotificationCategory category) {
    state = category;
  }
}

final notificationSelectedTabProvider =
    NotifierProvider<NotificationSelectedTabNotifier, NotificationCategory>(
  NotificationSelectedTabNotifier.new,
);

class NotificationState {
  final List<AppNotification> items;
  final bool isLoading;
  final int? serverUnreadCount;

  const NotificationState({
    this.items = const [],
    this.isLoading = false,
    this.serverUnreadCount,
  });

  int get unreadCount =>
      serverUnreadCount ?? items.where((n) => !n.isRead).length;
  int get allCount => items.length;

  List<AppNotification> getFiltered(NotificationCategory category) {
    if (category == NotificationCategory.all) return items;
    return items.where((n) => n.category == category).toList();
  }

  NotificationState copyWith({
    List<AppNotification>? items,
    bool? isLoading,
    int? serverUnreadCount,
  }) {
    return NotificationState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      serverUnreadCount: serverUnreadCount ?? this.serverUnreadCount,
    );
  }
}

class NotificationNotifier extends Notifier<NotificationState> {
  @override
  NotificationState build() {
    final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
    if (userId == null || userId.isEmpty) {
      return const NotificationState();
    }
    // Schedule asynchronous load after build completes returning initial state
    Future.microtask(() => loadNotifications());
    return const NotificationState(isLoading: true);
  }

  /// Fetches the live unread notifications counter (GET /notifications/unread-count)
  Future<void> fetchUnreadCount() async {
    final repo = ref.read(notificationRepositoryProvider);
    try {
      final count = await repo.getUnreadCount();
      state = state.copyWith(serverUnreadCount: count);
    } catch (_) {}
  }

  /// Loads notifications from the live server inbox (GET /notifications)
  Future<void> loadNotifications() async {
    final repo = ref.read(notificationRepositoryProvider);
    try {
      state = state.copyWith(isLoading: true);
      final items =
          await repo.getNotifications(category: NotificationCategory.all);
      final count = await repo.getUnreadCount();
      state = NotificationState(
        items: items,
        isLoading: false,
        serverUnreadCount: count,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Marks a specific notification as read (PATCH /notifications/:id/read)
  Future<void> markAsRead(String id) async {
    final updated = state.items.map((n) {
      if (n.id == id) return n.copyWith(isRead: true);
      return n;
    }).toList();
    final newCount = (state.unreadCount > 0) ? state.unreadCount - 1 : 0;
    state = state.copyWith(items: updated, serverUnreadCount: newCount);

    final repo = ref.read(notificationRepositoryProvider);
    try {
      await repo.markAsRead(id);
    } catch (_) {}
  }

  /// Marks all notifications as read (PATCH /notifications/read-all)
  Future<void> markAllAsRead() async {
    final updated = state.items.map((n) => n.copyWith(isRead: true)).toList();
    state = state.copyWith(items: updated, serverUnreadCount: 0);

    final repo = ref.read(notificationRepositoryProvider);
    try {
      await repo.markAllAsRead();
    } catch (_) {}
  }

  /// Clears all notifications from the inbox view and marks them read on server
  Future<void> clearAll() async {
    state = const NotificationState(
      items: [],
      isLoading: false,
      serverUnreadCount: 0,
    );

    final repo = ref.read(notificationRepositoryProvider);
    try {
      await repo.markAllAsRead();
    } catch (_) {}
  }
}

final notificationProvider =
    NotifierProvider<NotificationNotifier, NotificationState>(
  NotificationNotifier.new,
);

final unreadNotificationCountProvider = Provider<int>((ref) {
  return ref.watch(notificationProvider).unreadCount;
});
