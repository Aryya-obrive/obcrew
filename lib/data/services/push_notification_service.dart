import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/booking_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/notification_provider.dart';
import 'crew_socket_service.dart';

/// Parses an FCM [RemoteMessage.data] map into a [BookingItem] when it
/// represents a `NEW_JOB_OFFER` push notification.
BookingItem? parseFcmJobOffer(Map<String, dynamic> data) {
  if (data.isEmpty) return null;
  final type = (data['type'] ?? data['eventType'] ?? '').toString().toUpperCase();
  if (type != 'NEW_JOB_OFFER') return null;

  Map<String, dynamic> innerData = data;
  final rawInner = data['data'];
  if (rawInner is Map) {
    innerData = Map<String, dynamic>.from(rawInner);
  } else if (rawInner is String && rawInner.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(rawInner);
      if (decoded is Map) {
        innerData = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
  }

  return parseNewJobOfferNotification({
    'type': type,
    'data': innerData,
  });
}

/// Manages Firebase Cloud Messaging (FCM) device token registration and
/// foreground / background / terminated push notification handling.
class PushNotificationService {
  static const String _cacheKey = 'obcrew_fcm_registered_key_v1';
  static bool _listenersAttached = false;
  static bool _initialMessageChecked = false;
  static String? _lastRegisteredKey;
  static Future<void>? _syncInFlight;
  static StreamSubscription<String>? _tokenRefreshSub;
  static StreamSubscription<RemoteMessage>? _onMessageSub;
  static StreamSubscription<RemoteMessage>? _onOpenedAppSub;

  static String get _apiBaseUrl {
    if (dotenv.isInitialized) {
      final url = dotenv.maybeGet('OBPARK_API_BASE_URL')?.trim();
      if (url != null && url.isNotEmpty) {
        return url.replaceAll(RegExp(r'/+$'), '');
      }
    }
    return 'https://api.obpark.in';
  }

  static String _buildRegistrationKey({
    required String userId,
    required String token,
  }) =>
      '$_apiBaseUrl|$userId|$token';

  static String get _platformName {
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return 'IOS';
    }
    return 'ANDROID';
  }

  /// Requests permission (when [requestPermissions] is true), registers the
  /// device FCM token with `POST /notifications/device-token`, and binds FCM
  /// listeners once. Serialized to prevent overlapping permission prompts.
  static Future<void> syncAndListen(
    Ref ref, {
    bool requestPermissions = true,
  }) async {
    if (_syncInFlight != null) {
      await _syncInFlight;
      // After awaiting any earlier non-interactive sync, run a fresh check
      // if this caller explicitly requested interactive OS permission prompts.
      if (!requestPermissions) return;
    }

    final future = _doSyncAndListen(
      ref,
      requestPermissions: requestPermissions,
    );
    _syncInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_syncInFlight, future)) {
        _syncInFlight = null;
      }
    }
  }

  static Future<void> _doSyncAndListen(
    Ref ref, {
    required bool requestPermissions,
  }) async {
    try {
      if (Firebase.apps.isEmpty) return;

      final messaging = FirebaseMessaging.instance;
      if (requestPermissions) {
        final settings = await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        debugPrint(
          '[OBCrew FCM] Permission status=${settings.authorizationStatus.name}',
        );
      } else {
        final settings = await messaging.getNotificationSettings();
        debugPrint(
          '[OBCrew FCM] Passive permission status=${settings.authorizationStatus.name}',
        );
      }

      final userId = ref.read(authNotifierProvider).user?.id.trim() ?? '';
      if (userId.isEmpty) return;
      String? token;
      try {
        token = await messaging.getToken();
      } catch (_) {}
      if ((token == null || token.isEmpty) && requestPermissions) {
        // On a cold first install, Firebase Messaging can return null briefly
        // while the installation ID / Play Services registration completes.
        await Future<void>.delayed(const Duration(seconds: 2));
        try {
          token = await messaging.getToken();
        } catch (_) {}
      }
      debugPrint(
        '[OBCrew FCM] getToken=${token == null ? "null" : "len=${token.length}"} userId=$userId',
      );
      if (token != null && token.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final cachedKey = _lastRegisteredKey ?? prefs.getString(_cacheKey);
        final currentKey = _buildRegistrationKey(userId: userId, token: token);
        debugPrint(
          '[OBCrew FCM] tokenCacheMatch=${currentKey == cachedKey} baseUrl=$_apiBaseUrl',
        );

        if (currentKey != _lastRegisteredKey) {
          final ok = await ref.read(notificationRepositoryProvider).registerDeviceToken(
                fcmToken: token,
                platform: _platformName,
              );
          debugPrint(
            '[OBCrew FCM] POST /notifications/device-token ok=$ok baseUrl=$_apiBaseUrl userId=$userId',
          );
          if (ok) {
            _lastRegisteredKey = currentKey;
            await prefs.setString(_cacheKey, currentKey);
          }
        }
      }

      if (!_listenersAttached) {
        _listenersAttached = true;

        _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) async {
          if (newToken.isEmpty) return;
          try {
            final uid = ref.read(authNotifierProvider).user?.id.trim() ?? '';
            final ok = await ref
                .read(notificationRepositoryProvider)
                .registerDeviceToken(
                  fcmToken: newToken,
                  platform: _platformName,
                );
            if (ok) {
              final key = _buildRegistrationKey(userId: uid, token: newToken);
              _lastRegisteredKey = key;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(_cacheKey, key);
            }
          } catch (_) {}
        });

        _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
          _handleRemoteMessage(ref, message);
        });

        _onOpenedAppSub =
            FirebaseMessaging.onMessageOpenedApp.listen((message) {
          _handleRemoteMessage(ref, message);
        });
      }

      if (!_initialMessageChecked) {
        _initialMessageChecked = true;
        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          _handleRemoteMessage(ref, initialMessage);
        }
      }
    } catch (e) {
      debugPrint('[OBCrew FCM] Sync/listen skipped or failed: $e');
    }
  }

  static void _handleRemoteMessage(Ref ref, RemoteMessage message) {
    try {
      unawaited(ref.read(notificationProvider.notifier).loadNotifications());
      final offer = parseFcmJobOffer(message.data);
      if (offer != null) {
        ref.read(activeBookingProvider.notifier).receiveJobOffer(offer);
        return;
      }
      final quoteAlert = parseQuoteStatusNotification(message.data);
      if (quoteAlert != null) {
        ref.read(activeBookingProvider.notifier).handleQuoteStatusAlert(quoteAlert);
      }
    } catch (e) {
      debugPrint('[OBCrew FCM] Failed to handle remote message: $e');
    }
  }

  /// Detaches active FCM stream listeners (e.g. on logout).
  static Future<void> disposeListeners() async {
    await _tokenRefreshSub?.cancel();
    await _onMessageSub?.cancel();
    await _onOpenedAppSub?.cancel();
    _tokenRefreshSub = null;
    _onMessageSub = null;
    _onOpenedAppSub = null;
    _listenersAttached = false;
    _lastRegisteredKey = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
    } catch (_) {}
  }
}
