import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repositories/http_auth_repository.dart';
import '../domain/entities/auth/auth_models.dart';
import '../domain/repositories/auth_repository.dart';
import 'kyc_provider.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final AuthUser? user;
  final String? errorMessage;
  final String? pendingFirebaseIdToken;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.pendingFirebaseIdToken,
  });

  bool get isLoading => status == AuthStatus.loading;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
  bool get hasError => status == AuthStatus.error && errorMessage != null;
  bool get hasPendingFirebaseToken =>
      pendingFirebaseIdToken != null && pendingFirebaseIdToken!.isNotEmpty;

  factory AuthState.initial() => const AuthState(status: AuthStatus.initial);

  factory AuthState.loading({String? pendingFirebaseIdToken}) => AuthState(
        status: AuthStatus.loading,
        pendingFirebaseIdToken: pendingFirebaseIdToken,
      );

  factory AuthState.authenticated(AuthUser user) =>
      AuthState(status: AuthStatus.authenticated, user: user);

  factory AuthState.unauthenticated({String? pendingFirebaseIdToken}) =>
      AuthState(
        status: AuthStatus.unauthenticated,
        pendingFirebaseIdToken: pendingFirebaseIdToken,
      );

  factory AuthState.error(
    String message, {
    String? pendingFirebaseIdToken,
    AuthUser? user,
  }) =>
      AuthState(
        status: AuthStatus.error,
        user: user,
        errorMessage: message,
        pendingFirebaseIdToken: pendingFirebaseIdToken,
      );
}

/// Dependency injection provider for [AuthRepository].
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return HttpAuthRepository();
});

/// Reactive notifier managing authentication state, session persistence, and login flows.
class AuthNotifier extends Notifier<AuthState> {
  Future<AuthState>? _restoreInFlight;

  @override
  AuthState build() {
    restoreSession();
    return AuthState.initial();
  }

  /// Decodes base64Url JWT payload without external library dependencies.
  Map<String, dynamic> _decodeJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      final normalized = base64Url.normalize(parts[1]);
      final payload = utf8.decode(base64Url.decode(normalized));
      return jsonDecode(payload) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  /// Clears residual onboarding flags across all phone number permutations.
  Future<void> _clearStaleOnboardingFlags(String rawPhone) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
      final last10 =
          digits.length > 10 ? digits.substring(digits.length - 10) : digits;

      final keysToClean = {
        digits,
        last10,
        if (last10.isNotEmpty) '91$last10',
        if (digits.isNotEmpty) '+$digits',
        if (last10.isNotEmpty) '+91$last10',
      };

      for (final k in keysToClean) {
        if (k.isNotEmpty) {
          await prefs.setBool('obcrew_onboarding_completed_$k', true);
          await prefs.remove('obcrew_at_verify_documents_$k');
          await prefs.remove('obcrew_kyc_under_review_$k');
        }
      }
    } catch (_) {}
  }

  /// Restores active session from secure storage or cloud backend.
  /// Deduplicated so concurrent callers (AuthNotifier.build + SplashScreen)
  /// share one single-flight restoration and never race on token refresh.
  Future<AuthState> restoreSession() {
    if (_restoreInFlight != null) {
      return _restoreInFlight!;
    }
    final future = _doRestoreSession();
    _restoreInFlight = future;
    return future.whenComplete(() {
      if (identical(_restoreInFlight, future)) {
        _restoreInFlight = null;
      }
    });
  }

  Future<AuthState> _doRestoreSession() async {
    final repo = ref.read(authRepositoryProvider);
    final hasToken = await repo.isAuthenticated();
    if (!ref.mounted) return AuthState.unauthenticated();

    if (!hasToken) {
      state = AuthState.unauthenticated();
      return state;
    }

    var savedUser = await repo.getSavedUser();
    if (!ref.mounted) return AuthState.unauthenticated();

    // 1. Instantly inspect JWT payload to heal stale kycStatus, role, or mismatched user ID
    final token = await repo.getSavedAccessToken();
    if (!ref.mounted) return AuthState.unauthenticated();
    var jwtSub = '';
    if (token != null && token.isNotEmpty) {
      final claims = _decodeJwt(token);
      jwtSub = (claims['sub'] ?? claims['userId'] ?? '') as String;
      final jwtKyc = claims['kycStatus'] as String?;
      final jwtRole = claims['role'] as String?;
      final jwtPhone = claims['phoneNumber'] as String?;

      if (savedUser != null) {
        if (jwtSub.isNotEmpty && savedUser.id != jwtSub) {
          savedUser = savedUser.copyWith(id: jwtSub);
        }
        if (jwtKyc != null &&
            jwtKyc.isNotEmpty &&
            jwtKyc.toUpperCase() != 'DRAFT') {
          savedUser = savedUser.copyWith(
            kycStatus: jwtKyc.toUpperCase(),
            role:
                (jwtRole != null && jwtRole.isNotEmpty)
                    ? jwtRole.toUpperCase()
                    : savedUser.role,
            phoneNumber:
                (jwtPhone != null && jwtPhone.isNotEmpty)
                    ? jwtPhone
                    : savedUser.phoneNumber,
          );
        }
      } else if (jwtKyc != null) {
        savedUser = AuthUser(
          id: jwtSub,
          phoneNumber: jwtPhone ?? '',
          role: (jwtRole ?? 'DRIVER').toUpperCase(),
          kycStatus: jwtKyc.toUpperCase(),
        );
      }
    }

    if (savedUser != null) {
      if (!ref.mounted) return AuthState.unauthenticated();
      state = AuthState.authenticated(savedUser);
      if (savedUser.isKycVerified) {
        await _clearStaleOnboardingFlags(savedUser.phoneNumber);
      }
    }

    // 2. Fetch live profile in background with 25-second tolerance for Render container spin-up
    try {
      var liveUser = await repo.getCrewProfile().timeout(
        const Duration(seconds: 25),
      );
      if (!ref.mounted) return AuthState.unauthenticated();
      if (liveUser != null) {
        if (jwtSub.isNotEmpty && liveUser.id != jwtSub) {
          liveUser = liveUser.copyWith(id: jwtSub);
        }
        state = AuthState.authenticated(liveUser);
        if (liveUser.isKycVerified) {
          await _clearStaleOnboardingFlags(liveUser.phoneNumber);
        }
      }
    } catch (_) {}

    return ref.mounted ? state : AuthState.unauthenticated();
  }

  /// Initializes the partner crew profile role on the cloud backend.
  Future<bool> initCrewProfile({required String serviceType}) async {
    final repo = ref.read(authRepositoryProvider);
    try {
      final success = await repo.initCrewProfile(serviceType: serviceType);
      if (success) {
        final updatedUser = await repo.getSavedUser();
        if (updatedUser != null) {
          state = AuthState.authenticated(updatedUser);
        }
      }
      return success;
    } on AuthException catch (e) {
      state = AuthState.error(
        e.message,
        pendingFirebaseIdToken: state.pendingFirebaseIdToken,
        user: state.user,
      );
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Refreshes the crew profile directly from GET /crew/profile/me.
  Future<AuthUser?> getCrewProfile() async {
    final repo = ref.read(authRepositoryProvider);
    final user = await repo.getCrewProfile();
    if (user != null) {
      state = AuthState.authenticated(user);
    }
    return user;
  }

  /// Executes mobile login against the backend API using the mock developer bypass.
  Future<bool> loginWithMobile({
    required String phone,
    String role = 'DRIVER',
  }) async {
    state = AuthState.loading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.loginWithMobile(
        phoneNumber: phone,
        targetRole: role,
      );

      state = AuthState.authenticated(response.user);
      return true;
    } on AuthException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = AuthState.error('Authentication error. Please try again.');
      return false;
    }
  }

  /// Dispatches a 6-digit verification code to the partner's WhatsApp number.
  Future<bool> sendWhatsAppOtp({
    required String phone,
    String? role,
  }) async {
    try {
      final repo = ref.read(authRepositoryProvider);
      return await repo.sendWhatsAppOtp(phoneNumber: phone, targetRole: role);
    } on AuthException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = const AuthState(
        status: AuthStatus.error,
        errorMessage: 'Failed to send WhatsApp OTP. Please try again.',
      );
      return false;
    }
  }

  /// Verifies WhatsApp OTP and authenticates the user session.
  Future<bool> verifyWhatsAppOtp({
    required String phone,
    required String otp,
    String? role,
  }) async {
    state = AuthState.loading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.verifyWhatsAppOtp(
        phoneNumber: phone,
        otp: otp,
        targetRole: role,
      );
      state = AuthState.authenticated(response.user);
      return true;
    } on AuthException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = const AuthState(
        status: AuthStatus.error,
        errorMessage: 'OTP verification failed. Please try again.',
      );
      return false;
    }
  }

  /// Authenticates with Google + Firebase and holds the token until the user
  /// chooses Driver or Mechanic on the role selection screen (never calling
  /// POST /auth/login before a role is selected, so new users aren't defaulted
  /// to DRIVER by the backend).
  Future<bool> startGoogleAuthForRoleSelection() async {
    state = AuthState.loading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final idToken = await repo.authenticateGoogleWithFirebase();
      state = AuthState.unauthenticated(pendingFirebaseIdToken: idToken);
      return true;
    } on AuthException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = AuthState.error('Google sign-in error: $e');
      return false;
    }
  }

  /// Authenticates (and optionally registers when [allowRegistration] is true)
  /// with Email + Password in Firebase and holds the token until role selection
  /// and KYC onboarding (never calling POST /auth/login without targetRole).
  Future<bool> startEmailAuthForRoleSelection({
    required String email,
    required String password,
    bool allowRegistration = false,
  }) async {
    state = AuthState.loading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final idToken = await repo.authenticateEmailWithFirebase(
        email: email,
        password: password,
        allowRegistration: allowRegistration,
      );
      state = AuthState.unauthenticated(pendingFirebaseIdToken: idToken);
      return true;
    } on AuthException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = AuthState.error('Email login error: $e');
      return false;
    }
  }

  /// Exchanges the held Firebase ID token together with the selected role
  /// (`DRIVER` or `MECHANIC`) via `POST /auth/login`.
  Future<bool> completeFirebaseLoginWithRole({required String role}) async {
    final token = state.pendingFirebaseIdToken;
    if (token == null || token.isEmpty) {
      state = AuthState.error('Session expired. Please sign in again.');
      return false;
    }

    state = AuthState.loading(pendingFirebaseIdToken: token);
    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.loginWithFirebaseToken(
        firebaseIdToken: token,
        targetRole: role,
      );
      state = AuthState.authenticated(response.user);
      return true;
    } on AuthException catch (e) {
      // Keep pendingFirebaseIdToken so user can switch role card on 403 conflict.
      state = AuthState.error(e.message, pendingFirebaseIdToken: token);
      return false;
    } catch (e) {
      state = AuthState.error(
        'Login failed: $e',
        pendingFirebaseIdToken: token,
      );
      return false;
    }
  }

  /// Authenticates using Google Sign-In and exchanges token with backend.
  Future<bool> loginWithGoogle({String? role}) async {
    state = AuthState.loading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.loginWithGoogle(targetRole: role);
      state = AuthState.authenticated(response.user);
      return true;
    } on AuthException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = AuthState.error('Google sign-in error: $e');
      return false;
    }
  }

  /// Authenticates using Email and Password via Firebase.
  Future<bool> loginWithEmailPassword({
    required String email,
    required String password,
    String? role,
  }) async {
    state = AuthState.loading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.loginWithEmailPassword(
        email: email,
        password: password,
        targetRole: role,
      );
      state = AuthState.authenticated(response.user);
      return true;
    } on AuthException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = AuthState.error('Email login error: $e');
      return false;
    }
  }

  /// Sends a 6-digit SMS OTP using Firebase Phone Auth.
  Future<void> sendFirebasePhoneOtp({
    required String phone,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String errorMessage) onError,
    void Function(AuthUser user)? onAutoVerified,
    String? role,
  }) async {
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.sendFirebasePhoneOtp(
        phoneNumber: phone,
        targetRole: role,
        onCodeSent: onCodeSent,
        onError: (err) {
          state = AuthState.error(err);
          onError(err);
        },
        onAutoVerified: (response) {
          state = AuthState.authenticated(response.user);
          if (onAutoVerified != null) onAutoVerified(response.user);
        },
      );
    } catch (e) {
      onError(e.toString());
    }
  }

  /// Verifies Firebase Phone SMS OTP code.
  Future<bool> verifyFirebasePhoneOtp({
    required String verificationId,
    required String smsCode,
    required String phone,
    String? role,
  }) async {
    state = AuthState.loading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.verifyFirebasePhoneOtp(
        verificationId: verificationId,
        smsCode: smsCode,
        targetRole: role,
        phoneNumber: phone,
      );
      state = AuthState.authenticated(response.user);
      return true;
    } on AuthException catch (e) {
      state = AuthState.error(e.message);
      return false;
    } catch (e) {
      state = AuthState.error('Verification error: $e');
      return false;
    }
  }

  /// Updates profile details (Full Name, City, Email, Role) on the cloud server.
  /// Returns null on success, or the specific error message on failure.
  Future<String?> updateBasicInfo({
    required String fullName,
    required String city,
    required String email,
    required String serviceType,
    String? phoneNumber,
  }) async {
    try {
      final repo = ref.read(authRepositoryProvider);
      final success = await repo.updateBasicInfo(
        fullName: fullName,
        city: city,
        email: email,
        serviceType: serviceType,
        phoneNumber: phoneNumber,
      );

      if (success) {
        final updatedUser = await repo.getSavedUser();
        if (updatedUser != null) {
          state = AuthState.authenticated(updatedUser);
        }
        return null;
      }
      return 'Could not save profile details. Please try again.';
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Failed to save profile: $e';
    }
  }

  /// Clears stored credentials and resets state.
  Future<void> logout() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.logout();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('obcrew_cached_is_online');
      await prefs.remove('obcrew_saved_partner_name');
      await prefs.remove('obcrew_saved_phone');
      await prefs.remove('obcrew_current_login_phone');
      await prefs.remove('obcrew_partner_avatar_path');
      await prefs.remove('obcrew_partner_avatar_local_path');
    } catch (_) {}
    ref.invalidate(kycNotifierProvider);
    state = AuthState.unauthenticated();
  }

  /// Clears any transient error message.
  void clearError() {
    if (state.hasError) {
      state = AuthState.initial();
    }
  }
}

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
