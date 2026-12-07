import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/repositories/http_profile_repository.dart';
import '../domain/entities/profile_models.dart';
import '../domain/repositories/profile_repository.dart';
import '../domain/services/image_picker_service.dart';
import 'auth_provider.dart';
import 'kyc_provider.dart';

/// Dependency injection provider for ProfileRepository
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  ref.watch(authNotifierProvider.select((s) => s.user?.id));
  final authRepo = ref.watch(authRepositoryProvider);
  final kycRepo = ref.watch(kycRepositoryProvider);
  final repo = HttpProfileRepository(
    authRepository: authRepo,
    kycRepository: kycRepo,
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// Reactive Notifier managing partner profile data, avatar persistence, and telemetry updates
class ProfileNotifier extends Notifier<PartnerProfile> {
  static const String avatarPrefKey = 'obcrew_partner_avatar_path';
  static const String avatarLocalFallbackKey =
      'obcrew_partner_avatar_local_path';
  static String avatarLocalFallbackForUser(String userId) =>
      'obcrew_avatar_local_$userId';
  StreamSubscription<PartnerProfile>? _subscription;

  @override
  PartnerProfile build() {
    ref.onDispose(() {
      _subscription?.cancel();
    });

    final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
    final repo = ref.watch(profileRepositoryProvider);
    final initial = PartnerProfile.initial();

    if (userId == null || userId.isEmpty) {
      return initial;
    }

    _subscription?.cancel();
    _subscription = repo.watchProfile(partnerId: userId).listen((profile) {
      state = profile;
    });

    _loadPersistedData();

    return initial;
  }

  static String formatPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
    } else if (digits.length > 10 && digits.startsWith('91')) {
      final ten = digits.substring(digits.length - 10);
      return '+91 ${ten.substring(0, 5)} ${ten.substring(5)}';
    }
    return raw.startsWith('+') ? raw : '+$raw';
  }

  Future<void> _loadPersistedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedAvatar = prefs.getString(avatarPrefKey) ??
          (state.partnerId.isNotEmpty
              ? prefs.getString(avatarLocalFallbackForUser(state.partnerId))
              : null);
      final savedPhone = prefs.getString('obcrew_saved_phone') ??
          prefs.getString('obcrew_current_login_phone');
      final savedName = prefs.getString('obcrew_saved_partner_name');
      final cleanDigits = savedPhone?.replaceAll(RegExp(r'\D'), '') ?? '';
      final savedEmail = cleanDigits.isNotEmpty
          ? (prefs.getString('obcrew_email_$cleanDigits') ??
              prefs.getString('obcrew_email_$savedPhone'))
          : null;

      var updated = state;
      if (savedAvatar != null && savedAvatar.isNotEmpty) {
        updated = updated.copyWith(avatarUrl: savedAvatar);
      }
      if (savedPhone != null && savedPhone.isNotEmpty) {
        updated = updated.copyWith(phoneNumber: formatPhone(savedPhone));
      }
      if (savedName != null &&
          savedName.isNotEmpty &&
          savedName != 'Nikhil' &&
          savedName != 'Nikhil Pathak') {
        updated = updated.copyWith(fullName: savedName);
      }
      if (savedEmail != null &&
          savedEmail.trim().isNotEmpty &&
          savedEmail != 'nikhil.pathak@obcrew.com') {
        updated = updated.copyWith(email: savedEmail.trim());
      }
      state = updated;
    } catch (_) {}

    // Fetch latest live profile from server
    await refreshProfile();
  }

  Future<void> refreshProfile() async {
    try {
      final repo = ref.read(profileRepositoryProvider);
      final profile = await repo.getProfile(partnerId: state.partnerId);
      state = (profile.avatarUrl.isEmpty && state.avatarUrl.isNotEmpty)
          ? profile.copyWith(avatarUrl: state.avatarUrl)
          : profile;
    } catch (_) {}
  }

  void setEmail(String email) {
    if (email.trim().isEmpty) return;
    state = state.copyWith(email: email.trim());
  }

  void setPhoneNumber(String phone) {
    if (phone.trim().isEmpty) return;
    state = state.copyWith(phoneNumber: formatPhone(phone));
  }

  void setPartnerName(String name) {
    if (name.trim().isEmpty) return;
    state = state.copyWith(fullName: name.trim());
  }

  Future<void> updateDetails({
    String? fullName,
    String? phoneNumber,
    String? email,
    String? city,
  }) async {
    final repo = ref.read(profileRepositoryProvider);
    final updated = await repo.updateProfile(
      partnerId: state.partnerId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      city: city,
    );
    state = updated;
  }

  Future<bool> sendPhoneOtp({
    required String newPhoneNumber,
    String channel = 'WHATSAPP',
  }) {
    return ref.read(authRepositoryProvider).sendProfilePhoneOtp(
          newPhoneNumber: newPhoneNumber,
          channel: channel,
        );
  }

  Future<bool> verifyAndSavePhone({
    required String newPhoneNumber,
    required String channel,
    String? otp,
    String? firebaseIdToken,
  }) async {
    final ok = await ref.read(authRepositoryProvider).updateProfilePhone(
          newPhoneNumber: newPhoneNumber,
          channel: channel,
          otp: otp,
          firebaseIdToken: firebaseIdToken,
        );
    if (ok) {
      final digits = newPhoneNumber.replaceAll(RegExp(r'\D'), '');
      final last10 =
          digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      try {
        final prefs = await SharedPreferences.getInstance();
        if (last10.isNotEmpty) {
          await prefs.setString('obcrew_current_login_phone', last10);
          await prefs.setString('obcrew_saved_phone', last10);
        }
      } catch (_) {}
      state = state.copyWith(phoneNumber: formatPhone(newPhoneNumber));
    }
    return ok;
  }

  Future<bool> sendEmailOtp({required String newEmail}) {
    return ref.read(authRepositoryProvider).sendProfileEmailOtp(
          newEmail: newEmail,
        );
  }

  Future<bool> verifyAndSaveEmail({
    required String newEmail,
    required String otp,
  }) async {
    final ok = await ref.read(authRepositoryProvider).updateProfileEmail(
          newEmail: newEmail,
          otp: otp,
        );
    if (ok) {
      final trimmed = newEmail.trim();
      try {
        final prefs = await SharedPreferences.getInstance();
        final phone = prefs.getString('obcrew_current_login_phone') ??
            state.phoneNumber;
        final digits = phone.replaceAll(RegExp(r'\D'), '');
        final last10 =
            digits.length > 10 ? digits.substring(digits.length - 10) : digits;
        for (final k in {digits, last10}) {
          if (k.isNotEmpty) {
            await prefs.setString('obcrew_email_$k', trimmed);
          }
        }
      } catch (_) {}
      state = state.copyWith(email: trimmed);
    }
    return ok;
  }

  Future<void> updateAvatar(String avatarPath) async {
    final repo = ref.read(profileRepositoryProvider);
    final updated = await repo.updateAvatar(
      partnerId: state.partnerId,
      avatarPath: avatarPath,
    );
    state = updated;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (avatarPath.isNotEmpty) {
        await prefs.setString(avatarPrefKey, updated.avatarUrl);
        if (!avatarPath.startsWith('http://') &&
            !avatarPath.startsWith('https://')) {
          await prefs.setString(avatarLocalFallbackKey, avatarPath);
          if (state.partnerId.isNotEmpty) {
            await prefs.setString(
              avatarLocalFallbackForUser(state.partnerId),
              avatarPath,
            );
          }
        }
      } else {
        await prefs.remove(avatarPrefKey);
        await prefs.remove(avatarLocalFallbackKey);
        if (state.partnerId.isNotEmpty) {
          await prefs.remove(avatarLocalFallbackForUser(state.partnerId));
        }
      }
    } catch (_) {}
  }

  Future<void> removeAvatar() async {
    await updateAvatar('');
  }

  Future<bool> pickAndSetAvatar({required bool fromCamera}) async {
    final picker = ref.read(imagePickerServiceProvider);
    final path = fromCamera
        ? await picker.pickFromCamera()
        : await picker.pickFromGallery();
    if (path != null && path.trim().isNotEmpty) {
      await updateAvatar(path);
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    final repo = ref.read(profileRepositoryProvider);
    await repo.logout();
    state = PartnerProfile.initial(name: 'Partner');
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, PartnerProfile>(
  ProfileNotifier.new,
);
