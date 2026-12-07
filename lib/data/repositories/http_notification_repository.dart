import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../domain/entities/notification_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/notification_repository.dart';
import 'http_auth_repository.dart';

/// Concrete HTTP repository communicating with ObPark live backend
/// for user notification inbox and real-time badge counts.
class HttpNotificationRepository implements NotificationRepository {
  final http.Client _client;
  final AuthRepository _authRepository;
  final String _baseUrl;

  final StreamController<List<AppNotification>> _controller =
      StreamController<List<AppNotification>>.broadcast();

  HttpNotificationRepository({
    http.Client? client,
    AuthRepository? authRepository,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _authRepository = authRepository ?? HttpAuthRepository(),
        _baseUrl = baseUrl ?? 'https://api.obpark.in';

  Future<Map<String, String>> _getHeaders() async {
    final token = await _authRepository.getSavedAccessToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  @override
  Future<List<AppNotification>> getNotifications({
    NotificationCategory category = NotificationCategory.all,
  }) async {
    final uri = Uri.parse('$_baseUrl/notifications?page=1&limit=50');
    var headers = await _getHeaders();

    try {
      var response = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 401) {
        final newTokens = await _authRepository.refreshToken();
        if (newTokens != null) {
          headers = await _getHeaders();
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
        }
      }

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

        if (category == NotificationCategory.all) {
          return items;
        }
        return items.where((n) => n.category == category).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<int> getUnreadCount() async {
    final uri = Uri.parse('$_baseUrl/notifications/unread-count');
    var headers = await _getHeaders();

    try {
      var response = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 401) {
        final newTokens = await _authRepository.refreshToken();
        if (newTokens != null) {
          headers = await _getHeaders();
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['unreadCount'] as int? ?? 0;
      }
    } catch (_) {}
    return 0;
  }

  @override
  Future<void> markAsRead(String id) async {
    final uri = Uri.parse('$_baseUrl/notifications/$id/read');
    var headers = await _getHeaders();

    try {
      var response = await _client
          .patch(uri, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 401) {
        final newTokens = await _authRepository.refreshToken();
        if (newTokens != null) {
          headers = await _getHeaders();
          await _client
              .patch(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
        }
      }
    } catch (_) {}
  }

  @override
  Future<void> markAllAsRead() async {
    final uri = Uri.parse('$_baseUrl/notifications/read-all');
    var headers = await _getHeaders();

    try {
      var response = await _client
          .patch(uri, headers: headers)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 401) {
        final newTokens = await _authRepository.refreshToken();
        if (newTokens != null) {
          headers = await _getHeaders();
          await _client
              .patch(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
        }
      }
    } catch (_) {}
  }

  @override
  Future<bool> registerDeviceToken({
    required String fcmToken,
    required String platform,
  }) async {
    if (fcmToken.trim().isEmpty) return false;
    final uri = Uri.parse('$_baseUrl/notifications/device-token');
    var headers = await _getHeaders();
    final payload = jsonEncode({
      'fcmToken': fcmToken.trim(),
      'platform': platform.toUpperCase(),
    });

    try {
      var response = await _client
          .post(uri, headers: headers, body: payload)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 401) {
        final newTokens = await _authRepository.refreshToken();
        if (newTokens != null) {
          headers = await _getHeaders();
          response = await _client
              .post(uri, headers: headers, body: payload)
              .timeout(const Duration(seconds: 15));
        }
      }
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
    final uri = Uri.parse('$_baseUrl/notifications/test');
    var headers = await _getHeaders();
    final payload = jsonEncode({'title': title, 'message': message});

    try {
      var response = await _client
          .post(uri, headers: headers, body: payload)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 401) {
        final newTokens = await _authRepository.refreshToken();
        if (newTokens != null) {
          headers = await _getHeaders();
          response = await _client
              .post(uri, headers: headers, body: payload)
              .timeout(const Duration(seconds: 15));
        }
      }
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<List<AppNotification>> watchNotifications() {
    return _controller.stream;
  }
}
