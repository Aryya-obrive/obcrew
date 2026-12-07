import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/booking_models.dart';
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
  static bool _listenersAttached = false;
  static bool _initialMessageChecked = false;
  static String? _lastRegisteredToken;
  static StreamSubscription<String>? _tokenRefreshSub;
  static StreamSubscription<RemoteMessage>? _onMessageSub;
  static StreamSubscription<RemoteMessage>? _onOpenedAppSub;

  static String get _platformName {
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return 'IOS';
    }
    return 'ANDROID';
  }

  /// Requests permission, registers the device FCM token with
  /// `POST /notifications/device-token`, and binds FCM listeners once.
  static Future<void> syncAndListen(Ref ref) async {
    try {
      if (Firebase.apps.isEmpty) return;

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty && token != _lastRegisteredToken) {
        final ok = await ref.read(notificationRepositoryProvider).registerDeviceToken(
              fcmToken: token,
              platform: _platformName,
            );
        if (ok) {
          _lastRegisteredToken = token;
        }
      }

      if (!_listenersAttached) {
        _listenersAttached = true;

        _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) async {
          if (newToken.isEmpty) return;
          try {
            final ok = await ref
                .read(notificationRepositoryProvider)
                .registerDeviceToken(
                  fcmToken: newToken,
                  platform: _platformName,
                );
            if (ok) {
              _lastRegisteredToken = newToken;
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
    _lastRegisteredToken = null;
  }
}
