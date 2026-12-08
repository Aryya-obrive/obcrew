import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../domain/entities/notification_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/notification_repository.dart';
import '../services/crew_api_client.dart';

/// Concrete HTTP repository communicating with ObPark live backend
/// for user notification inbox and real-time badge counts.
class HttpNotificationRepository implements NotificationRepository {
  final CrewApiClient _api;

  final StreamController<List<AppNotification>> _controller =
      StreamController<List<AppNotification>>.broadcast();

  HttpNotificationRepository({
    http.Client? client,
    AuthRepository? authRepository,
    String? baseUrl,
  }) : _api = CrewApiClient(
          client: client,
          authRepository: authRepository,
          baseUrl: baseUrl,
        );

  @override
  Future<List<AppNotification>> getNotifications({
    NotificationCategory category = NotificationCategory.all,
  }) async {
    try {
      final response = await _api.get(
        '/notifications',
        queryParameters: {'page': '1', 'limit': '50'},
      );

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        List rawItems = [];
        if (data is Map<String, dynamic>) {
          rawItems = (data['items'] as List?) ??
              (data['notifications'] as List?) ??
              (data['data'] as List?) ??
              [];
        } else if (data is List) {
          rawItems = data;
        }

        final items = <AppNotification>[];
        for (final item in rawItems) {
          if (item is Map<String, dynamic>) {
            try {
              items.add(AppNotification.fromJson(item));
            } catch (_) {}
          }
        }

        _controller.add(items);
        return category == NotificationCategory.all
            ? items
            : items.where((n) => n.category == category).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<int> getUnreadCount() async {
    try {
      final response = await _api.get('/notifications/unread-count');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['unreadCount'] as int? ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  @override
  Future<void> markAsRead(String id) async {
    try {
      await _api.patch('/notifications/$id/read');
    } catch (_) {}
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await _api.patch('/notifications/read-all');
    } catch (_) {}
  }

  @override
  Future<bool> registerDeviceToken({
    required String fcmToken,
    required String platform,
  }) async {
    if (fcmToken.trim().isEmpty) return false;
    try {
      final response = await _api.post(
        '/notifications/device-token',
        body: {
          'fcmToken': fcmToken.trim(),
          'platform': platform.toUpperCase(),
        },
      );
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> sendTestNotification({
    String title = 'Test',
    String message = 'Ping',
  }) async {
    try {
      final response = await _api.post(
        '/notifications/test',
        body: {'title': title, 'message': message},
      );
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<List<AppNotification>> watchNotifications() => _controller.stream;
}
