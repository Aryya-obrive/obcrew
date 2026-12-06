import '../entities/profile_models.dart';

/// Abstract contract for managing partner profile and real-time telemetry
abstract class ProfileRepository {
  /// Fetch the partner profile snapshot
  Future<PartnerProfile> getProfile({required String partnerId});

  /// Real-time stream of partner profile updates
  Stream<PartnerProfile> watchProfile({required String partnerId});

  /// Update editable profile fields (name, phone, email, city)
  Future<PartnerProfile> updateProfile({
    required String partnerId,
    String? fullName,
    String? phoneNumber,
    String? email,
    String? city,
  });

  /// Request profile photo update
  Future<PartnerProfile> updateAvatar({
    required String partnerId,
    required String avatarPath,
  });

  /// Trigger logout and clear tokens
  Future<void> logout();

  /// Dispose resources
  void dispose();
}

