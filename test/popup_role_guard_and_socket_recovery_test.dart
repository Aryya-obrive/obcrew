import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
// ignore: implementation_imports
import 'package:socket_io_client/src/manager.dart';

import 'package:obcrew_app/data/repositories/http_auth_repository.dart';
import 'package:obcrew_app/data/services/crew_socket_service.dart';
import 'package:obcrew_app/domain/entities/auth/auth_models.dart';
import 'package:obcrew_app/domain/entities/booking_models.dart';
import 'package:obcrew_app/domain/entities/location_models.dart';
import 'package:obcrew_app/domain/repositories/location_repository.dart';
import 'package:obcrew_app/providers/location_provider.dart';
import 'package:obcrew_app/screens/jobs/widgets/booking_otp_dialog.dart';
import 'package:obcrew_app/screens/jobs/widgets/incoming_job_offer_dialog.dart';

class _InMemoryStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = {};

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
    if (value != null) _store[key] = value;
  }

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
      _store[key];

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
    _store.remove(key);
  }
}

class _PermissionReactiveLocationRepo implements LocationRepository {
  LocationPermissionStatus currentPermission = LocationPermissionStatus.denied;
  int streamCalls = 0;

  @override
  Future<LocationPermissionStatus> checkPermission() async => currentPermission;

  @override
  Future<LocationPermissionStatus> requestPermission() async =>
      currentPermission;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<DriverLocation> getCurrentLocation() async => DriverLocation(
        latitude: 23.0225,
        longitude: 72.5714,
        timestamp: DateTime(2026, 12, 27),
      );

  @override
  Stream<DriverLocation> getDriverLocationStream({
    int distanceFilterMetres = 5,
  }) {
    streamCalls++;
    return Stream.value(
      DriverLocation(
        latitude: 23.0225,
        longitude: 72.5714,
        timestamp: DateTime(2026, 12, 27),
      ),
    );
  }

  @override
  void dispose() {}
}

class _FakeManager extends Fake implements Manager {
  @override
  Map<dynamic, dynamic>? options;
  final Map<String, List<Function(dynamic)>> handlers = {};

  _FakeManager([this.options]);

  @override
  Function() on(String event, dynamic Function(dynamic data) handler) {
    handlers.putIfAbsent(event, () => []).add(handler);
    return () => handlers[event]?.remove(handler);
  }

  void trigger(String event, [dynamic data]) {
    for (final h in handlers[event] ?? const <Function(dynamic)>[]) {
      h(data);
    }
  }
}

class _FakeCrewSocket extends Fake implements socket_io.Socket {
  final Map<String, List<Function(dynamic)>> _handlers = {};
  late final _FakeManager _manager;

  @override
  Manager get io => _manager;

  @override
  bool connected = false;

  @override
  bool active = true;

  @override
  dynamic auth;

  _FakeCrewSocket(Map<dynamic, dynamic> opts) {
    auth = opts['auth'];
    _manager = _FakeManager(opts);
  }

  @override
  Function() on(String event, dynamic Function(dynamic data) handler) {
    _handlers.putIfAbsent(event, () => []).add(handler);
    return () => _handlers[event]?.remove(handler);
  }

  @override
  socket_io.Socket onAny(dynamic Function(String event, dynamic data) handler) =>
      this;

  @override
  socket_io.Socket connect() => this;

  @override
  void dispose() {
    connected = false;
    active = false;
  }

  void trigger(String event, [dynamic data]) {
    for (final h in _handlers[event] ?? const <Function(dynamic)>[]) {
      h(data);
    }
    _manager.trigger(event, data);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Popup readability & button visibility', () {
    testWidgets(
      'IncomingJobOfferDialog renders high-opacity card and clear buttons for Driver and Mechanic',
      (tester) async {
        const driverOffer = BookingItem(
          id: 'bk-drv-1',
          bookingCode: 'OB-DRV-101',
          status: BookingStatus.dispatched,
          serviceType: BookingServiceType.driver,
          pickupAddress: 'SG Highway',
          dropoffAddress: 'Airport T1',
          distanceKm: 4.5,
          durationMinutes: 12,
          fare: BookingFare(estimatedFare: 320),
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: IncomingJobOfferDialog(
                  booking: driverOffer,
                  onViewMap: () {},
                  onAccepted: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('NEW RIDE REQUEST'), findsOneWidget);
        expect(find.text('VIEW ON MAP'), findsOneWidget);
        expect(find.text('DECLINE'), findsOneWidget);
        expect(find.text('ACCEPT TRIP'), findsOneWidget);

        const mechOffer = BookingItem(
          id: 'bk-mech-1',
          bookingCode: 'OB-MECH-202',
          status: BookingStatus.dispatched,
          serviceType: BookingServiceType.mechanic,
          pickupAddress: 'Navrangpura',
          fare: BookingFare(estimatedFare: 550),
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: IncomingJobOfferDialog(
                  booking: mechOffer,
                  onViewMap: () {},
                  onAccepted: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('NEW SERVICE REQUEST'), findsOneWidget);
        expect(find.text('ACCEPT JOB'), findsOneWidget);
        expect(find.text('DECLINE'), findsOneWidget);
      },
    );

    testWidgets(
      'BookingOtpDialog uses opaque card and submits 4-digit OTP cleanly',
      (tester) async {
        String? capturedOtp;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    capturedOtp = await showBookingOtpDialog(ctx);
                  },
                  child: const Text('Open OTP'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open OTP'));
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Enter Customer OTP'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Verify'), findsOneWidget);

        final fields = find.byType(TextField);
        expect(fields, findsNWidgets(4));
        await tester.enterText(fields.at(0), '1');
        await tester.enterText(fields.at(1), '2');
        await tester.enterText(fields.at(2), '3');
        await tester.enterText(fields.at(3), '4');
        await tester.tap(find.text('Verify'));
        await tester.pumpAndSettle();

        expect(capturedOtp, '1234');
      },
    );
  });

  group('Role conflict enforcement in HttpAuthRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('rejects existing Mechanic logging in with DRIVER targetRole even on HTTP 200', () async {
      final storage = _InMemoryStorage();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'u-mech-1',
                'phoneNumber': '+919999999999',
                'firstName': 'Ramesh',
                'role': 'MECHANIC',
                'kycStatus': 'VERIFIED',
              },
              'tokens': {
                'accessToken': 'a.b.c',
                'refreshToken': 'r.t.k',
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final repo = HttpAuthRepository(
        client: client,
        storage: storage,
      );

      await expectLater(
        () => repo.loginWithMobile(
          phoneNumber: '9999999999',
          targetRole: 'DRIVER',
        ),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains("I'M A MECHANIC")),
        ),
      );
      expect(await repo.getSavedUser(), isNull);
      expect(await repo.getSavedAccessToken(), isNull);
    });

    test('rejects existing Driver (even DRAFT) choosing MECHANIC when crew profile exists', () async {
      final storage = _InMemoryStorage();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/whatsapp/verify-otp')) {
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'u-drv-1',
                'phoneNumber': '+918888888888',
                'firstName': 'User',
                'role': 'DRIVER',
                'kycStatus': 'DRAFT',
              },
              'tokens': {
                'accessToken': 'a.b.c',
                'refreshToken': 'r.t.k',
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/crew/profile/me')) {
          return http.Response(
            jsonEncode({'serviceType': 'DRIVER', 'kycStatus': 'DRAFT'}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final repo = HttpAuthRepository(
        client: client,
        storage: storage,
      );

      await expectLater(
        () => repo.verifyWhatsAppOtp(
          phoneNumber: '8888888888',
          otp: '654321',
          targetRole: 'MECHANIC',
        ),
        throwsA(
          isA<AuthException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message', contains("I'M A DRIVER")),
        ),
      );
      expect(await repo.getSavedAccessToken(), isNull);
    });

    test('allows brand-new DRAFT user without crew profile to initialize as MECHANIC', () async {
      final storage = _InMemoryStorage();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/whatsapp/verify-otp')) {
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'u-new-1',
                'phoneNumber': '+917777777777',
                'firstName': 'User',
                'role': 'DRIVER',
                'kycStatus': 'DRAFT',
              },
              'tokens': {
                'accessToken': 'a.b.c',
                'refreshToken': 'r.t.k',
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/crew/profile/me')) {
          return http.Response('{}', 404);
        }
        return http.Response('{}', 404);
      });

      final repo = HttpAuthRepository(
        client: client,
        storage: storage,
      );

      final res = await repo.verifyWhatsAppOtp(
        phoneNumber: '7777777777',
        otp: '654321',
        targetRole: 'MECHANIC',
      );
      expect(res.user.id, 'u-new-1');
    });
  });

  group('Fresh-install permission & socket reconnect recovery', () {
    test('driverLocationStreamProvider skips denied GPS stream and starts once granted', () async {
      final repo = _PermissionReactiveLocationRepo();
      final container = ProviderContainer(
        overrides: [locationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // Initial check with denied permission must NOT call getDriverLocationStream
      final sub = container.listen(driverLocationStreamProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      expect(repo.streamCalls, 0);

      // Grant permission & trigger request -> stream auto-starts without container restart
      repo.currentPermission = LocationPermissionStatus.granted;
      await container.read(locationPermissionProvider.notifier).request();
      await Future<void>.delayed(Duration.zero);

      expect(repo.streamCalls, 1);
      expect(sub.read().value?.latitude, 23.0225);
      sub.close();
    });

    test('CrewLocationSocketService invokes onConnected on connect and reconnect', () {
      _FakeCrewSocket? socket;
      final service = CrewLocationSocketService(
        socketFactory: (url, opts) {
          socket = _FakeCrewSocket(opts);
          return socket!;
        },
      );

      var connectedHits = 0;
      service.connect(
        crewId: 'crew-99',
        accessToken: 'h.p.s',
        onConnected: () => connectedHits++,
      );

      socket!.connected = true;
      socket!.trigger('connect');
      expect(connectedHits, 1);

      socket!.trigger('reconnect');
      expect(connectedHits, 2);
    });
  });
}
