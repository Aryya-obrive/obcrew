import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/profile_models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/kyc_repository.dart';
import '../../domain/repositories/profile_repository.dart';

/// Live HTTP implementation of ProfileRepository backed by GET /crew/profile/me
class HttpProfileRepository implements ProfileRepository {
  final AuthRepository authRepository;
  final KycRepository kycRepository;

  PartnerProfile _profile;
  final StreamController<PartnerProfile> _controller =
      StreamController<PartnerProfile>.broadcast();

  HttpProfileRepository({
    required this.authRepository,
    required this.kycRepository,
    String initialName = 'Partner',
  }) : _profile = PartnerProfile.initial(
         name: initialName,
         kycStatus: 'APPROVED',
       );

  @override
  Future<PartnerProfile> getProfile({required String partnerId}) async {
    try {
      final user = await authRepository.getCrewProfile() ??
          await authRepository.getBaseProfile();
      final kycData = await kycRepository.getKycProfile();
      final prefs = await SharedPreferences.getInstance();

      final currentPhone = prefs.getString('obcrew_current_login_phone') ??
          (user?.phoneNumber ?? '');
      final cleanDigits = currentPhone.replaceAll(RegExp(r'\D'), '');

      // Resolve bank account
      String bankMasked = 'Not linked';
      final serverBank = kycData?['bankAccountNumberMasked'] as String?;
      if (serverBank != null && serverBank.trim().isNotEmpty) {
        bankMasked = serverBank.trim();
      }

      // Resolve name
      String name = _profile.fullName;
      if (user != null &&
          user.firstName.trim().isNotEmpty &&
          user.firstName.trim().toLowerCase() != 'user') {
        name = user.fullName.trim();
      } else {
        final savedName = cleanDigits.isNotEmpty
            ? prefs.getString('obcrew_name_$cleanDigits')
            : prefs.getString('obcrew_saved_partner_name');
        if (savedName != null && savedName.trim().isNotEmpty) {
          name = savedName.trim();
        }
      }

      // Resolve role
      final role = (user?.role ?? '').toUpperCase();
      final isMechanic = role == 'MECHANIC';
      final roleLabel = isMechanic ? 'Mechanic Partner' : 'Driver Partner';

      // Resolve KYC status
      final savedUser = await authRepository.getSavedUser();
      final kycStatus = (user?.kycStatus ??
              savedUser?.kycStatus ??
              kycData?['kycStatus'] ??
              _profile.kycStatus)
          .toString()
          .toUpperCase();

      final isApproved = kycStatus == 'APPROVED' || kycStatus == 'VERIFIED';

      var avatarUrl = user?.profileImage?.isNotEmpty == true
          ? user!.profileImage!
          : _profile.avatarUrl;
      if (avatarUrl.isEmpty) {
        final remotePhoto = await authRepository.getProfilePhotoUrl();
        if (remotePhoto != null && remotePhoto.isNotEmpty) {
          avatarUrl = remotePhoto;
        }
      }
      if (avatarUrl.startsWith('/') &&
          !avatarUrl.startsWith('/data/') &&
          !avatarUrl.startsWith('/storage/') &&
          !avatarUrl.startsWith('/var/')) {
        avatarUrl = 'https://api.obpark.in$avatarUrl';
      } else if (avatarUrl.isNotEmpty &&
          !avatarUrl.startsWith('/') &&
          !avatarUrl.startsWith('http://') &&
          !avatarUrl.startsWith('https://') &&
          !avatarUrl.startsWith('assets/')) {
        avatarUrl = 'https://api.obpark.in/uploads/$avatarUrl';
      }
      if (avatarUrl.isEmpty) {
        final cachedAvatar = prefs.getString('obcrew_partner_avatar_path');
        if (cachedAvatar != null && cachedAvatar.isNotEmpty) {
          avatarUrl = cachedAvatar;
        }
      }

      final resolvedEmail = user?.email?.isNotEmpty == true
          ? user!.email!
          : (prefs.getString('obcrew_email_$cleanDigits') ?? _profile.email);
      final resolvedCity = user?.city?.isNotEmpty == true
          ? user!.city!
          : (prefs.getString('obcrew_city_$cleanDigits') ?? _profile.city);

      final rawKyc = kycData?['data'];
      final kycPayload = rawKyc is Map<String, dynamic> ? rawKyc : kycData;
      final nestedCrewProfile = kycPayload?['crewProfile'] is Map<String, dynamic>
          ? kycPayload!['crewProfile'] as Map<String, dynamic>
          : (kycPayload?['user'] is Map<String, dynamic> &&
                  (kycPayload!['user'] as Map<String, dynamic>)['crewProfile']
                      is Map<String, dynamic>
              ? (kycPayload['user'] as Map<String, dynamic>)['crewProfile']
                  as Map<String, dynamic>
              : null);
      final rawAvgRating = kycPayload?['avgRating'] ??
          kycPayload?['rating'] ??
          nestedCrewProfile?['avgRating'] ??
          nestedCrewProfile?['rating'];
      debugPrint(
        '[OBCrew Profile] /crew/profile/me rating=$rawAvgRating '
        'totalRatings=${kycPayload?['totalRatings'] ?? nestedCrewProfile?['totalRatings']} '
        'totalJobs=${kycPayload?['totalJobsCompleted'] ?? nestedCrewProfile?['totalJobsCompleted']}',
      );
      final parsedRating = PartnerProfile.parseRating(
        rawAvgRating,
        fallback: 0.0,
      );
      final parsedTotalRatings =
          (kycPayload?['totalRatings'] as num?)?.toInt() ??
              (nestedCrewProfile?['totalRatings'] as num?)?.toInt() ??
              (kycPayload?['totalJobsCompleted'] as num?)?.toInt() ??
              (nestedCrewProfile?['totalJobsCompleted'] as num?)?.toInt() ??
              0;
      final parsedTotalJobs =
          (kycPayload?['totalJobsCompleted'] as num?)?.toInt() ??
              (nestedCrewProfile?['totalJobsCompleted'] as num?)?.toInt() ??
              0;

      final tierValue = (kycPayload?['tierLevel'] as String?)?.trim();
      final expValue = (kycPayload?['experienceLevel'] as String?)?.trim();

      _profile = _profile.copyWith(
        partnerId: user?.id.isNotEmpty == true ? user!.id : partnerId,
        fullName: name,
        partnerTypeLabel: roleLabel,
        rating: parsedRating,
        ratingTripsCount: parsedTotalRatings,
        tierLevel: (tierValue != null && tierValue.isNotEmpty) ? tierValue : '—',
        experienceLevel:
            (expValue != null && expValue.isNotEmpty) ? expValue : '—',
        phoneNumber: user?.phoneNumber.isNotEmpty == true
            ? user!.phoneNumber
            : _profile.phoneNumber,
        email: resolvedEmail,
        city: resolvedCity,
        avatarUrl: avatarUrl,
        bankAccountMasked: bankMasked,
        kycStatus: kycStatus,
        isDocumentsVerified: isApproved,
        isPersonalInfoVerified: user != null &&
            user.firstName.trim().isNotEmpty &&
            user.phoneNumber.trim().isNotEmpty,
        telemetry: _profile.telemetry.copyWith(
          rating: parsedRating,
          totalTrips: parsedTotalJobs,
        ),
      );

      _controller.add(_profile);
    } catch (_) {}

    return _profile;
  }

  @override
  Stream<PartnerProfile> watchProfile({required String partnerId}) {
    return _controller.stream;
  }

  @override
  Future<PartnerProfile> updateProfile({
    required String partnerId,
    String? fullName,
    String? phoneNumber,
    String? email,
    String? city,
  }) async {
    final nameToUpdate = (fullName ?? _profile.fullName).trim();
    final emailToUpdate = (email ?? _profile.email).trim();
    final savedUser = await authRepository.getSavedUser();
    final savedRole = savedUser?.role.trim().toUpperCase() ?? '';
    final role = (savedRole == 'MECHANIC' ||
            _profile.partnerTypeLabel.toUpperCase().contains('MECHANIC'))
        ? 'MECHANIC'
        : 'DRIVER';

    final prefs = await SharedPreferences.getInstance();
    final currentPhone = prefs.getString('obcrew_current_login_phone') ??
        _profile.phoneNumber;
    final cleanDigits = currentPhone.replaceAll(RegExp(r'\D'), '');
    final last10 = cleanDigits.length > 10
        ? cleanDigits.substring(cleanDigits.length - 10)
        : cleanDigits;
    final savedCity = (last10.isNotEmpty
            ? prefs.getString('obcrew_city_$last10')
            : null) ??
        (cleanDigits.isNotEmpty
            ? prefs.getString('obcrew_city_$cleanDigits')
            : null);
    final cityToUpdate = (city != null && city.trim().isNotEmpty)
        ? city.trim()
        : ((savedCity != null && savedCity.trim().isNotEmpty)
            ? savedCity.trim()
            : (_profile.city.isNotEmpty ? _profile.city : 'Mumbai'));

    final success = await authRepository.updateBasicInfo(
      fullName: nameToUpdate,
      city: cityToUpdate,
      email: emailToUpdate,
      serviceType: role,
    );

    if (success) {
      // Sync local cache so future tab opens/restarts don't overwrite with stale data
      await prefs.setString('obcrew_saved_partner_name', nameToUpdate);
      for (final key in {cleanDigits, last10}) {
        if (key.isNotEmpty) {
          await prefs.setString('obcrew_name_$key', nameToUpdate);
          if (cityToUpdate.isNotEmpty) {
            await prefs.setString('obcrew_city_$key', cityToUpdate);
          }
          if (emailToUpdate.isNotEmpty) {
            await prefs.setString('obcrew_email_$key', emailToUpdate);
          }
        }
      }

      _profile = _profile.copyWith(
        fullName: nameToUpdate,
        email: emailToUpdate,
        city: cityToUpdate,
      );
      _controller.add(_profile);
    }

    return _profile;
  }

  @override
  Future<PartnerProfile> updateAvatar({
    required String partnerId,
    required String avatarPath,
  }) async {
    if (avatarPath.isEmpty) {
      await authRepository.deleteProfilePhoto();
      _profile = _profile.copyWith(avatarUrl: '');
      _controller.add(_profile);
      return _profile;
    }

    try {
      final remoteUrl = await authRepository.uploadProfilePhoto(avatarPath);
      _profile = _profile.copyWith(avatarUrl: remoteUrl ?? avatarPath);
      _controller.add(_profile);
    } catch (_) {
      _profile = _profile.copyWith(avatarUrl: avatarPath);
      _controller.add(_profile);
    }
    return _profile;
  }

  @override
  Future<void> logout() async {
    try {
      await authRepository.logout();
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.close();
  }
}
