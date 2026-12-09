import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:obcrew_app/data/repositories/http_auth_repository.dart';
import 'package:obcrew_app/domain/entities/auth/auth_models.dart';
import 'package:obcrew_app/providers/auth_provider.dart';

class MockStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _data = {};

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
    if (value != null) {
      _data[key] = value;
    }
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
  }) async {
    return _data[key];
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
    _data.remove(key);
  }
}

void main() {
  group('Auth Domain Models Unit Tests', () {
    test('AuthUser correctly parses from backend response and computes getters', () {
      final json = {
        'id': '1029c124-3809-49f2-b966-b802e958d9c4',
        'firebaseUid': 'mock_uid_9876543210',
        'phoneNumber': '+9876543210',
        'email': 'driver@obcrew.com',
        'firstName': 'Rajesh',
        'lastName': 'Kumar',
        'profileImage': null,
        'city': 'Ahmedabad',
        'role': 'DRIVER',
        'isActive': true,
        'kycStatus': 'VERIFIED',
        'createdAt': '2026-11-17T07:25:57.944Z',
        'updatedAt': '2026-11-17T08:17:00.471Z',
      };

      final user = AuthUser.fromJson(json);

      expect(user.id, '1029c124-3809-49f2-b966-b802e958d9c4');
      expect(user.phoneNumber, '+9876543210');
      expect(user.fullName, 'Rajesh Kumar');
      expect(user.isDriver, isTrue);
      expect(user.isMechanic, isFalse);
      expect(user.isKycVerified, isTrue);
      expect(user.toJson()['role'], 'DRIVER');
    });

    test('LoginResponse correctly parses tokens and user payload', () {
      final json = {
        'success': true,
        'message': 'Login successful.',
        'accessToken': 'header.payload.signature',
        'refreshToken': 'header.refresh.signature',
        'user': {
          'id': 'uuid-mechanic-1',
          'phoneNumber': '+9123456780',
          'role': 'MECHANIC',
          'kycStatus': 'DRAFT',
        },
      };

      final response = LoginResponse.fromJson(json);

      expect(response.success, isTrue);
      expect(response.message, 'Login successful.');
      expect(response.tokens.accessToken, 'header.payload.signature');
      expect(response.tokens.refreshToken, 'header.refresh.signature');
      expect(response.user.role, 'MECHANIC');
      expect(response.user.isMechanic, isTrue);
    });
  });

  group('HttpAuthRepository Unit Tests', () {
    test('loginWithMobile succeeds and persists tokens on 200 response', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/auth/login');
        expect(request.headers['Content-Type'], 'application/json');

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['firebaseIdToken'], 'mock-token-9876543210');
        expect(body['targetRole'], 'DRIVER');

        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login successful.',
            'accessToken': 'jwt_access_123',
            'refreshToken': 'jwt_refresh_456',
            'user': {
              'id': 'user_id_1',
              'phoneNumber': '+9876543210',
              'role': 'DRIVER',
              'isActive': true,
              'kycStatus': 'DRAFT',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final mockStorage = MockStorage();
      final repository = HttpAuthRepository(
        client: mockClient,
        storage: mockStorage,
      );

      final result = await repository.loginWithMobile(
        phoneNumber: '9876543210',
        targetRole: 'DRIVER',
      );

      expect(result.tokens.accessToken, 'jwt_access_123');
      expect(result.user.id, 'user_id_1');

      final savedToken = await repository.getSavedAccessToken();
      expect(savedToken, 'jwt_access_123');

      final savedUser = await repository.getSavedUser();
      expect(savedUser?.phoneNumber, '+9876543210');

      final isAuth = await repository.isAuthenticated();
      expect(isAuth, isTrue);

      await repository.logout();
      expect(await repository.isAuthenticated(), isFalse);
    });

    test('loginWithMobile throws AuthException on server error response', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'message': 'Invalid credentials or role mismatch',
            'error': 'Unauthorized',
            'statusCode': 401,
          }),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final repository = HttpAuthRepository(
        client: mockClient,
        storage: MockStorage(),
      );

      expect(
        () => repository.loginWithMobile(
          phoneNumber: '9876543210',
          targetRole: 'DRIVER',
        ),
        throwsA(isA<AuthException>().having(
          (e) => e.message,
          'message',
          contains('Invalid credentials or role mismatch'),
        )),
      );
    });

    test('loginWithMobile validates minimum 10 digits before network call', () async {
      final repository = HttpAuthRepository(
        client: MockClient((_) async => http.Response('{}', 200)),
        storage: MockStorage(),
      );

      expect(
        () => repository.loginWithMobile(
          phoneNumber: '12345',
          targetRole: 'DRIVER',
        ),
        throwsA(isA<AuthException>().having(
          (e) => e.message,
          'message',
          contains('10-digit'),
        )),
      );
    });

    test('updateBasicInfo successfully sends PATCH and updates user in storage', () async {
      final mockStorage = MockStorage();
      await mockStorage.write(key: 'obcrew_access_token', value: 'jwt_mock_token');
      await mockStorage.write(
        key: 'obcrew_user_data',
        value: jsonEncode({
          'id': 'user_1',
          'phoneNumber': '+9876543210',
          'role': 'DRIVER',
          'firstName': 'User',
          'kycStatus': 'DRAFT',
        }),
      );

      final mockClient = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.headers['Authorization'], 'Bearer jwt_mock_token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;

        if (request.url.path == '/profile') {
          expect(body['firstName'], 'Aryya');
          expect(body['lastName'], 'Patel');
          expect(body['city'], 'Ahmedabad');
          return http.Response(
            jsonEncode({
              'id': 'user_1',
              'firstName': 'Aryya',
              'lastName': 'Patel',
              'city': 'Ahmedabad',
              'kycStatus': 'DOCUMENTS_PENDING',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        expect(request.url.path, '/crew/profile/basic-info');
        expect(body['fullName'], 'Aryya Patel');
        expect(body['city'], 'Ahmedabad');
        return http.Response(
          jsonEncode({
            'id': 'profile_1',
            'serviceType': 'DRIVER',
            'kycStatus': 'DOCUMENTS_PENDING',
            'user': {
              'firstName': 'Aryya',
              'lastName': 'Patel',
              'city': 'Ahmedabad',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final repo = HttpAuthRepository(
        client: mockClient,
        storage: mockStorage,
      );

      final success = await repo.updateBasicInfo(
        fullName: 'Aryya Patel',
        city: 'Ahmedabad',
        email: 'aryya@example.com',
        serviceType: 'DRIVER',
      );

      expect(success, isTrue);
      final updatedUser = await repo.getSavedUser();
      expect(updatedUser?.firstName, 'Aryya');
      expect(updatedUser?.lastName, 'Patel');
      expect(updatedUser?.fullName, 'Aryya Patel');
      expect(updatedUser?.city, 'Ahmedabad');
      expect(updatedUser?.kycStatus, 'DOCUMENTS_PENDING');
    });
  });

  group('AuthNotifier & Riverpod State Flow Tests', () {
    test('AuthNotifier successfully logs in and updates state', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login successful.',
            'accessToken': 'token_abc',
            'refreshToken': 'token_xyz',
            'user': {
              'id': 'user_driver_77',
              'phoneNumber': '+9876543210',
              'role': 'DRIVER',
              'isActive': true,
              'kycStatus': 'DRAFT',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final mockRepo = HttpAuthRepository(
        client: mockClient,
        storage: MockStorage(),
      );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);

      final success = await notifier.loginWithMobile(
        phone: '9876543210',
        role: 'DRIVER',
      );

      expect(success, isTrue);

      final state = container.read(authNotifierProvider);
      expect(state.status, AuthStatus.authenticated);
      expect(state.user?.id, 'user_driver_77');
      expect(state.isAuthenticated, isTrue);
      expect(state.isLoading, isFalse);

      await notifier.logout();
      expect(container.read(authNotifierProvider).status, AuthStatus.unauthenticated);
    });
  });
}
