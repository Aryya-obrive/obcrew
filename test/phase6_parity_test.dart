import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obcrew_app/data/repositories/http_auth_repository.dart';
import 'package:obcrew_app/data/repositories/http_duty_repository.dart';
import 'package:obcrew_app/data/repositories/http_kyc_repository.dart';
import 'package:obcrew_app/data/repositories/http_notification_repository.dart';
import 'package:obcrew_app/data/services/push_notification_service.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> data;
  _InMemorySecureStorage([Map<String, String>? initial])
      : data = Map<String, String>.from(initial ?? {});

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      data[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    data.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    data.clear();
  }
}

String _sampleUserJson({String? email}) {
  return jsonEncode({
    'id': 'user-1',
    'phoneNumber': '+919876543210',
    'firstName': 'Aarav',
    'lastName': 'Sharma',
    'city': 'Guwahati',
    'email': ?email,
    'role': 'DRIVER',
    'kycStatus': 'VERIFIED',
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 6A - Profile City & OTP Endpoints', () {
    test('updateBasicInfo sends city and omits changed email from PATCH /profile', () async {
      final storage = _InMemorySecureStorage({
        'obcrew_access_token': 'jwt-token',
        'obcrew_user_data': _sampleUserJson(email: 'old@example.com'),
      });

      Map<String, dynamic>? capturedProfilePatch;
      final client = MockClient((req) async {
        if (req.method == 'PATCH' && req.url.path == '/profile') {
          capturedProfilePatch = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        if (req.method == 'PATCH' && req.url.path == '/crew/profile/basic-info') {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        return http.Response('Not found', 404);
      });

      final repo = HttpAuthRepository(client: client, storage: storage);
      final ok = await repo.updateBasicInfo(
        fullName: 'Aarav Sharma',
        city: 'Dibrugarh',
        email: 'new@example.com',
        serviceType: 'DRIVER',
      );

      expect(ok, isTrue);
      expect(capturedProfilePatch, isNotNull);
      expect(capturedProfilePatch!['city'], 'Dibrugarh');
      expect(capturedProfilePatch!['firstName'], 'Aarav');
      expect(capturedProfilePatch!['lastName'], 'Sharma');
      expect(capturedProfilePatch!.containsKey('email'), isFalse);
    });

    test('updateBasicInfo includes email on initial setup when existing email is empty', () async {
      final storage = _InMemorySecureStorage({
        'obcrew_access_token': 'jwt-token',
        'obcrew_user_data': _sampleUserJson(email: null),
      });

      Map<String, dynamic>? capturedProfilePatch;
      final client = MockClient((req) async {
        if (req.method == 'PATCH' && req.url.path == '/profile') {
          capturedProfilePatch = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        if (req.method == 'PATCH' && req.url.path == '/crew/profile/basic-info') {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        return http.Response('Not found', 404);
      });

      final repo = HttpAuthRepository(client: client, storage: storage);
      final ok = await repo.updateBasicInfo(
        fullName: 'Aarav Sharma',
        city: 'Guwahati',
        email: 'first@example.com',
        serviceType: 'MECHANIC',
      );

      expect(ok, isTrue);
      expect(capturedProfilePatch!['email'], 'first@example.com');
      expect(capturedProfilePatch!['city'], 'Guwahati');
    });

    test('sendProfileEmailOtp and updateProfileEmail hit Brevo email OTP endpoints', () async {
      final storage = _InMemorySecureStorage({
        'obcrew_access_token': 'jwt-token',
        'obcrew_user_data': _sampleUserJson(email: 'old@example.com'),
      });
      final calls = <String>[];
      Map<String, dynamic>? patchBody;

      final client = MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (req.method == 'POST' && req.url.path == '/profile/email/send-otp') {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        if (req.method == 'PATCH' && req.url.path == '/profile/email') {
          patchBody = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'email': 'verified@example.com'}), 200);
        }
        return http.Response('Not found', 404);
      });

      final repo = HttpAuthRepository(client: client, storage: storage);
      final sent = await repo.sendProfileEmailOtp(newEmail: 'verified@example.com');
      final verified = await repo.updateProfileEmail(
        newEmail: 'verified@example.com',
        otp: '123456',
      );

      expect(sent, isTrue);
      expect(verified, isTrue);
      expect(calls, [
        'POST /profile/email/send-otp',
        'PATCH /profile/email',
      ]);
      expect(patchBody, {'newEmail': 'verified@example.com', 'otp': '123456'});
    });

    test('sendProfilePhoneOtp and updateProfilePhone support WHATSAPP and FIREBASE channels', () async {
      final storage = _InMemorySecureStorage({
        'obcrew_access_token': 'jwt-token',
        'obcrew_user_data': _sampleUserJson(email: 'old@example.com'),
      });
      final bodies = <Map<String, dynamic>>[];

      final client = MockClient((req) async {
        bodies.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final repo = HttpAuthRepository(client: client, storage: storage);
      expect(
        await repo.sendProfilePhoneOtp(newPhoneNumber: '9876543211', channel: 'WHATSAPP'),
        isTrue,
      );
      expect(
        await repo.updateProfilePhone(
          newPhoneNumber: '9876543211',
          channel: 'WHATSAPP',
          otp: '654321',
        ),
        isTrue,
      );
      expect(
        await repo.updateProfilePhone(
          newPhoneNumber: '9876543212',
          channel: 'FIREBASE',
          firebaseIdToken: 'fb-id-token-xyz',
        ),
        isTrue,
      );

      expect(bodies[0]['channel'], 'WHATSAPP');
      expect(bodies[1], {
        'newPhoneNumber': '+919876543211',
        'channel': 'WHATSAPP',
        'otp': '654321',
      });
      expect(bodies[2], {
        'newPhoneNumber': '+919876543212',
        'channel': 'FIREBASE',
        'firebaseIdToken': 'fb-id-token-xyz',
      });
    });
  });

  group('Phase 6B - FCM Push Registration & NEW_JOB_OFFER Parsing', () {
    test('HttpNotificationRepository.registerDeviceToken posts fcmToken and platform', () async {
      final storage = _InMemorySecureStorage({'obcrew_access_token': 'jwt-token'});
      Map<String, dynamic>? posted;
      String? path;

      final client = MockClient((req) async {
        path = req.url.path;
        posted = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'ok': true}), 201);
      });

      final authRepo = HttpAuthRepository(client: client, storage: storage);
      final repo = HttpNotificationRepository(
        client: client,
        authRepository: authRepo,
        baseUrl: 'https://ob-park-backend.onrender.com',
      );

      final ok = await repo.registerDeviceToken(
        fcmToken: 'fcm-device-token-123',
        platform: 'ANDROID',
      );
      expect(ok, isTrue);
      expect(path, '/notifications/device-token');
      expect(posted, {
        'fcmToken': 'fcm-device-token-123',
        'platform': 'ANDROID',
      });
    });

    test('parseFcmJobOffer normalizes flat stringified FCM RemoteMessage.data map', () {
      final offer = parseFcmJobOffer({
        'type': 'NEW_JOB_OFFER',
        'bookingId': 'bk-fcm-900',
        'bookingCode': 'OB-MECH-900',
        'serviceType': 'MECHANIC',
        'pickupAddress': 'GS Road, Guwahati',
        'pickupLat': '26.1445',
        'pickupLng': '91.7362',
        'distanceKm': '4.2',
        'durationMinutes': '18',
        'estimatedFare': '350.5',
      });

      expect(offer, isNotNull);
      expect(offer!.id, 'bk-fcm-900');
      expect(offer.bookingCode, 'OB-MECH-900');
      expect(offer.serviceType, BookingServiceType.mechanic);
      expect(offer.status, BookingStatus.dispatched);
      expect(offer.distanceKm, closeTo(4.2, 0.001));
      expect(offer.durationMinutes, 18);
      expect(offer.fare.estimatedFare, closeTo(350.5, 0.001));
    });

    test('parseFcmJobOffer also supports nested JSON string in data field', () {
      final offer = parseFcmJobOffer({
        'type': 'NEW_JOB_OFFER',
        'data': jsonEncode({
          'bookingId': 'bk-nested-1',
          'serviceType': 'DRIVER',
          'pickupAddress': 'Beltola, Guwahati',
        }),
      });

      expect(offer, isNotNull);
      expect(offer!.id, 'bk-nested-1');
      expect(offer.serviceType, BookingServiceType.driver);
    });
  });

  group('Phase 6D - Agency Respond & Utility Endpoints', () {
    test('respondToAgencyInvite sends only action (ACCEPT/DECLINE), never status', () async {
      final storage = _InMemorySecureStorage({'obcrew_access_token': 'jwt-token'});
      Map<String, dynamic>? body;

      final client = MockClient((req) async {
        body = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final authRepo = HttpAuthRepository(client: client, storage: storage);
      final dutyRepo = HttpDutyRepository(
        client: client,
        authRepository: authRepo,
        baseUrl: 'https://ob-park-backend.onrender.com',
      );

      final accepted = await dutyRepo.respondToAgencyInvite(
        inviteId: 'inv-42',
        accept: true,
      );

      expect(accepted, isTrue);
      expect(body, {'action': 'ACCEPT'});
      expect(body!.containsKey('status'), isFalse);
    });

    test('HttpKycRepository.deleteMedia sends DELETE /media?path=...', () async {
      final storage = _InMemorySecureStorage({'obcrew_access_token': 'jwt-token'});
      http.Request? captured;

      final client = MockClient((req) async {
        captured = req;
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final authRepo = HttpAuthRepository(client: client, storage: storage);
      final kycRepo = HttpKycRepository(client: client, authRepository: authRepo);

      final deleted = await kycRepo.deleteMedia('kyc/doc-123.jpg');
      expect(deleted, isTrue);
      expect(captured?.method, 'DELETE');
      expect(captured?.url.path, '/media');
      expect(captured?.url.queryParameters['path'], 'kyc/doc-123.jpg');
    });

    test('getCurrentJwtUser and checkBackendHealth query utility endpoints', () async {
      final storage = _InMemorySecureStorage({'obcrew_access_token': 'jwt-token'});
      final client = MockClient((req) async {
        if (req.url.path == '/users/me') {
          return http.Response(jsonEncode({'userId': 'u-1', 'role': 'CREW'}), 200);
        }
        if (req.url.path == '/health/live') {
          return http.Response(jsonEncode({'status': 'ok'}), 200);
        }
        if (req.url.path == '/health/maps-service') {
          return http.Response('Service unavailable', 503);
        }
        return http.Response('Not found', 404);
      });

      final repo = HttpAuthRepository(client: client, storage: storage);
      final jwtUser = await repo.getCurrentJwtUser();
      final health = await repo.checkBackendHealth();

      expect(jwtUser, {'userId': 'u-1', 'role': 'CREW'});
      expect(health['live'], isTrue);
      expect(health['mapsService'], isFalse);
    });
  });
}
