import 'dart:async';
import '../../domain/entities/profile_models.dart';
import '../../domain/repositories/profile_repository.dart';

/// In-memory reactive implementation of ProfileRepository
class MockProfileRepository implements ProfileRepository {
  PartnerProfile _profile;
  final StreamController<PartnerProfile> _controller =
      StreamController<PartnerProfile>.broadcast();

  MockProfileRepository({String initialName = 'Nikhil Pathak'})
      : _profile = PartnerProfile.initial(name: initialName);

  @override
  Future<PartnerProfile> getProfile({required String partnerId}) async {
    await Future.delayed(const Duration(milliseconds: 150));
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
    await Future.delayed(const Duration(milliseconds: 200));
    _profile = _profile.copyWith(
      fullName: fullName ?? _profile.fullName,
      phoneNumber: phoneNumber ?? _profile.phoneNumber,
      email: email ?? _profile.email,
      city: city ?? _profile.city,
    );
    _controller.add(_profile);
    return _profile;
  }

  @override
  Future<PartnerProfile> updateAvatar({
    required String partnerId,
    required String avatarPath,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _profile = _profile.copyWith(avatarUrl: avatarPath);
    _controller.add(_profile);
    return _profile;
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 250));
  }

  @override
  void dispose() {
    _controller.close();
  }
}

