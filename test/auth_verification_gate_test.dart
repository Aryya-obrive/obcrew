import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:obcrew_app/data/repositories/http_auth_repository.dart';
import 'package:obcrew_app/domain/entities/auth/auth_models.dart';
import 'package:obcrew_app/domain/entities/partner_type.dart';
import 'package:obcrew_app/domain/repositories/auth_repository.dart';
import 'package:obcrew_app/providers/auth_provider.dart';
import 'package:obcrew_app/screens/auth/login_screen.dart';
import 'package:obcrew_app/screens/auth/widgets/whatsapp_otp_bottom_sheet.dart';
import 'package:obcrew_app/screens/home/main_shell_screen.dart';
import 'package:obcrew_app/screens/onboarding_kyc/choose_partner_type_screen.dart';
import 'package:obcrew_app/screens/onboarding_kyc/partner_profile_details_screen.dart';
import 'package:obcrew_app/screens/onboarding_kyc/verification_in_progress_screen.dart';
import 'package:obcrew_app/screens/onboarding_kyc/verify_documents_screen.dart';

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

class _StubGateAuthRepo extends Fake implements AuthRepository {
  final AuthUser? serverCrewProfile;
  bool sendWhatsAppOtpShouldFail = false;
  bool loginWithMobileCalled = false;
  int verifyWhatsAppCalls = 0;
  String? lastSendOtpRole;
  String? lastVerifyOtpRole;

  _StubGateAuthRepo({this.serverCrewProfile});

  @override
  Future<bool> isAuthenticated() async => serverCrewProfile != null;

  @override
  Future<AuthUser?> getSavedUser() async => serverCrewProfile;

  @override
  Future<AuthUser?> getCrewProfile() async => serverCrewProfile;

  @override
  Future<String?> getSavedAccessToken() async => null;

  @override
  Future<bool> sendWhatsAppOtp({
    required String phoneNumber,
    String? targetRole,
  }) async {
    lastSendOtpRole = targetRole;
    return !sendWhatsAppOtpShouldFail;
  }

  @override
  Future<LoginResponse> verifyWhatsAppOtp({
    required String phoneNumber,
    required String otp,
    String? targetRole,
  }) async {
    verifyWhatsAppCalls++;
    lastVerifyOtpRole = targetRole;
    return LoginResponse(
      success: true,
      message: 'Verified',
      tokens: const AuthTokens(accessToken: 'a.b.c', refreshToken: 'r.t'),
      user: serverCrewProfile ??
          AuthUser(
            id: 'u-1',
            phoneNumber: phoneNumber,
            firstName: 'Ramesh',
            role: (targetRole ?? 'DRIVER').toUpperCase(),
            kycStatus: 'PENDING',
          ),
    );
  }

  @override
  Future<void> sendFirebasePhoneOtp({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String errorMessage) onError,
    void Function(LoginResponse response)? onAutoVerified,
    String? targetRole,
  }) async {
    onCodeSent('ver-id-1', null);
  }

  @override
  Future<bool> initCrewProfile({required String serviceType}) async => true;

  @override
  Future<LoginResponse> loginWithMobile({
    required String phoneNumber,
    required String targetRole,
  }) async {
    loginWithMobileCalled = true;
    throw const AuthException('Should never be called');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Existence probe & optional-role OTP repository checks', () {
    test('probeExistingCrewWithFirebaseToken returns null and clears session when crew profile does not exist (404)', () async {
      final storage = _InMemoryStorage();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/login')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body.containsKey('targetRole'), isFalse);
          return http.Response(
            jsonEncode({
              'accessToken': 'tok.a.b',
              'refreshToken': 'ref.1',
              'user': {
                'id': 'u-cust-1',
                'phoneNumber': '+919999999999',
                'firstName': 'Aarav',
                'role': 'CUSTOMER',
                'kycStatus': 'DRAFT',
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/crew/profile/me')) {
          return http.Response('{"message":"Not found"}', 404);
        }
        return http.Response('{}', 404);
      });

      final repo = HttpAuthRepository(client: client, storage: storage);
      final found = await repo.probeExistingCrewWithFirebaseToken(
        firebaseIdToken: 'fb-id-tok',
      );

      expect(found, isNull);
      expect(await repo.getSavedAccessToken(), isNull);
      expect(await repo.getSavedUser(), isNull);
    });

    test('probeExistingCrewWithFirebaseToken returns locked crew user when CrewProfile exists', () async {
      final storage = _InMemoryStorage();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'accessToken': 'tok.mech.1',
              'refreshToken': 'ref.mech.1',
              'user': {
                'id': 'u-mech-1',
                'phoneNumber': '+918888888888',
                'role': 'MECHANIC',
                'kycStatus': 'PENDING',
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/crew/profile/me')) {
          return http.Response(
            jsonEncode({
              'userId': 'u-mech-1',
              'serviceType': 'MECHANIC',
              'kycStatus': 'UNDER_REVIEW',
              'user': {
                'firstName': 'Suresh',
                'phoneNumber': '+918888888888',
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final repo = HttpAuthRepository(client: client, storage: storage);
      final found = await repo.probeExistingCrewWithFirebaseToken(
        firebaseIdToken: 'fb-id-tok-2',
      );

      expect(found, isNotNull);
      expect(found!.role, 'MECHANIC');
      expect(found.kycStatus, 'UNDER_REVIEW');
      expect(found.isKycVerified, isFalse);
      expect(await repo.getSavedAccessToken(), 'tok.mech.1');
    });

    test('sendWhatsAppOtp & verifyWhatsAppOtp omit targetRole when checking unknown user existence', () async {
      final client = MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body.containsKey('targetRole'), isFalse);
        if (req.url.path.endsWith('/auth/whatsapp/send-otp')) {
          return http.Response('{"success":true}', 200);
        }
        return http.Response(
          jsonEncode({
            'accessToken': 'a.b.c',
            'refreshToken': 'r.t',
            'user': {
              'id': 'u-1',
              'phoneNumber': '+917777777777',
              'firstName': 'User',
              'role': 'DRIVER',
              'kycStatus': 'DRAFT',
            },
          }),
          200,
        );
      });

      final repo = HttpAuthRepository(client: client, storage: _InMemoryStorage());
      expect(await repo.sendWhatsAppOtp(phoneNumber: '7777777777'), isTrue);
      final res = await repo.verifyWhatsAppOtp(
        phoneNumber: '7777777777',
        otp: '654321',
      );
      expect(res.user.id, 'u-1');
    });
  });

  group('LoginScreen & KYC verification gates (no bypass)', () {
    testWidgets('Email modal separates Sign In vs Register Partner Account and validates confirm password', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_StubGateAuthRepo()),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      await tester.enterText(find.byType(TextField), 'newpartner@obcrew.in');
      await tester.tap(find.text('Continue with Email'));
      await tester.pumpAndSettle();

      // Defaults to strict Sign In mode (cannot silently register)
      expect(find.text('Email Sign In'), findsOneWidget);
      expect(find.text('Continue with Email'), findsNWidgets(2));
      expect(find.text('Confirm Password'), findsNothing);

      // Switch to explicit Register mode
      await tester.tap(find.text('New partner? Register with Email'));
      await tester.pumpAndSettle();

      expect(find.text('Register Partner Account'), findsOneWidget);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.text('Register with Email'), findsOneWidget);
    });

    testWidgets('Mobile login asks role FIRST on ChoosePartnerTypeScreen, then sends phone + selected role for OTP', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _StubGateAuthRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      await tester.tap(find.text('Continue with Mobile Number'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.tap(find.text('Continue with Mobile'));
      await tester.pumpAndSettle();

      // Step 1: Must land on ChoosePartnerTypeScreen first without firing OTP prematurely
      expect(find.byType(ChoosePartnerTypeScreen), findsOneWidget);
      expect(find.byType(WhatsAppOtpBottomSheet), findsNothing);
      expect(repo.lastSendOtpRole, isNull);
      expect(repo.loginWithMobileCalled, isFalse);

      // Step 2: Pick MECHANIC and tap Continue -> sends phone + MECHANIC role for OTP
      await tester.tap(find.text("I'M A MECHANIC"));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(repo.lastSendOtpRole, 'MECHANIC');
      expect(find.byType(WhatsAppOtpBottomSheet), findsOneWidget);

      // Verify OTP passes selected MECHANIC role to backend (never defaults to DRIVER)
      final otpFields = find.descendant(
        of: find.byType(WhatsAppOtpBottomSheet),
        matching: find.byType(TextField),
      );
      for (var i = 0; i < 6; i++) {
        await tester.enterText(otpFields.at(i), '${i + 1}');
      }
      await tester.pumpAndSettle();

      expect(repo.verifyWhatsAppCalls, 1);
      expect(repo.lastVerifyOtpRole, 'MECHANIC');
      expect(find.byType(MainShellScreen), findsNothing);
    });

    testWidgets('ChoosePartnerTypeScreen blocks non-approved KYC users from entering MainShellScreen after OTP', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({
        'obcrew_current_login_phone': '9876543210',
      });
      final pendingUser = const AuthUser(
        id: 'u-pending',
        phoneNumber: '+919876543210',
        firstName: 'Ramesh',
        role: 'MECHANIC',
        kycStatus: 'PENDING',
      );
      final repo = _StubGateAuthRepo(serverCrewProfile: pendingUser);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: ChoosePartnerTypeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Select Mechanic and continue to OTP sheet
      await tester.tap(find.text("I'M A MECHANIC"));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(WhatsAppOtpBottomSheet), findsOneWidget);

      // Enter 6-digit OTP inside sheet
      final otpFields = find.descendant(
        of: find.byType(WhatsAppOtpBottomSheet),
        matching: find.byType(TextField),
      );
      expect(otpFields, findsNWidgets(6));
      for (var i = 0; i < 6; i++) {
        await tester.enterText(otpFields.at(i), '${i + 1}');
      }
      await tester.pumpAndSettle();

      // Must route to VerificationInProgressScreen — NEVER MainShellScreen
      expect(repo.verifyWhatsAppCalls, 1);
      expect(find.byType(VerificationInProgressScreen), findsOneWidget);
      expect(find.byType(MainShellScreen), findsNothing);
      expect(find.byType(PartnerProfileDetailsScreen), findsNothing);
    });

    testWidgets('MainShellScreen rejects unverified authenticated users directly back to KYC verification', (tester) async {
      final unverifiedDriver = const AuthUser(
        id: 'u-unverified',
        phoneNumber: '+919111111111',
        firstName: 'Kiran',
        role: 'DRIVER',
        kycStatus: 'DOCUMENTS_PENDING',
      );
      final repo = _StubGateAuthRepo(serverCrewProfile: unverifiedDriver);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: MainShellScreen(
              partnerType: PartnerType.driver,
              partnerName: 'Kiran',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MainShellScreen), findsNothing);
      expect(find.byType(VerifyDocumentsScreen), findsOneWidget);
    });
  });
}
