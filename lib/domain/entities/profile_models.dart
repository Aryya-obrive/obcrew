/// Domain entities for the Profile feature in OBCREW.
class PartnerProfile {
  final String partnerId;
  final String fullName;
  final String partnerTypeLabel;
  final double rating;
  final int ratingTripsCount;
  final String tierLevel;
  final String experienceLevel;
  final String avatarUrl;
  final String phoneNumber;
  final String email;
  final String city;
  final String bankAccountMasked;
  final bool isPersonalInfoVerified;
  final bool isDocumentsVerified;
  final String kycStatus;
  final ProfileTelemetry telemetry;

  const PartnerProfile({
    required this.partnerId,
    required this.fullName,
    required this.partnerTypeLabel,
    required this.rating,
    required this.ratingTripsCount,
    required this.tierLevel,
    required this.experienceLevel,
    required this.avatarUrl,
    required this.phoneNumber,
    required this.email,
    this.city = '',
    required this.bankAccountMasked,
    required this.isPersonalInfoVerified,
    required this.isDocumentsVerified,
    this.kycStatus = 'APPROVED',
    required this.telemetry,
  });

  bool get hasCustomAvatar => avatarUrl.trim().isNotEmpty;
  bool get isApproved =>
      kycStatus.toUpperCase() == 'APPROVED' ||
      kycStatus.toUpperCase() == 'VERIFIED';
  bool get isUnderReview =>
      kycStatus.toUpperCase() == 'UNDER_REVIEW' ||
      kycStatus.toUpperCase() == 'SUBMITTED' ||
      kycStatus.toUpperCase() == 'PENDING';
  bool get isRejected => kycStatus.toUpperCase() == 'REJECTED';

  String get initials {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'U';
    final parts = trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  PartnerProfile copyWith({
    String? partnerId,
    String? fullName,
    String? partnerTypeLabel,
    double? rating,
    int? ratingTripsCount,
    String? tierLevel,
    String? experienceLevel,
    String? avatarUrl,
    String? phoneNumber,
    String? email,
    String? city,
    String? bankAccountMasked,
    bool? isPersonalInfoVerified,
    bool? isDocumentsVerified,
    String? kycStatus,
    ProfileTelemetry? telemetry,
  }) {
    return PartnerProfile(
      partnerId: partnerId ?? this.partnerId,
      fullName: fullName ?? this.fullName,
      partnerTypeLabel: partnerTypeLabel ?? this.partnerTypeLabel,
      rating: rating ?? this.rating,
      ratingTripsCount: ratingTripsCount ?? this.ratingTripsCount,
      tierLevel: tierLevel ?? this.tierLevel,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      city: city ?? this.city,
      bankAccountMasked: bankAccountMasked ?? this.bankAccountMasked,
      isPersonalInfoVerified: isPersonalInfoVerified ?? this.isPersonalInfoVerified,
      isDocumentsVerified: isDocumentsVerified ?? this.isDocumentsVerified,
      kycStatus: kycStatus ?? this.kycStatus,
      telemetry: telemetry ?? this.telemetry,
    );
  }

  Map<String, dynamic> toJson() => {
        'partnerId': partnerId,
        'fullName': fullName,
        'partnerTypeLabel': partnerTypeLabel,
        'rating': rating,
        'ratingTripsCount': ratingTripsCount,
        'tierLevel': tierLevel,
        'experienceLevel': experienceLevel,
        'avatarUrl': avatarUrl,
        'phoneNumber': phoneNumber,
        'email': email,
        'city': city,
        'bankAccountMasked': bankAccountMasked,
        'isPersonalInfoVerified': isPersonalInfoVerified,
        'isDocumentsVerified': isDocumentsVerified,
        'kycStatus': kycStatus,
        'telemetry': telemetry.toJson(),
      };

  static double parseRating(dynamic value, {double fallback = 4.8}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  factory PartnerProfile.fromJson(Map<String, dynamic> json) {
    final crewProfile = json['crewProfile'] as Map<String, dynamic>?;
    return PartnerProfile(
      partnerId: json['partnerId'] as String? ?? 'OBPDRV12856',
      fullName: json['fullName'] as String? ?? 'Nikhil Pathak',
      partnerTypeLabel: json['partnerTypeLabel'] as String? ?? 'Driver Partner',
      rating: parseRating(crewProfile?['avgRating'] ?? json['avgRating'] ?? json['rating']),
      ratingTripsCount: json['ratingTripsCount'] as int? ?? 235,
      tierLevel: json['tierLevel'] as String? ?? 'Gold',
      experienceLevel: json['experienceLevel'] as String? ?? '2+ Years',
      avatarUrl: json['avatarUrl'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      email: json['email'] as String? ?? 'nikhil.pathak@obcrew.com',
      city: json['city'] as String? ?? '',
      bankAccountMasked: json['bankAccountMasked'] as String? ?? 'Not linked',
      isPersonalInfoVerified: json['isPersonalInfoVerified'] as bool? ?? true,
      isDocumentsVerified: json['isDocumentsVerified'] as bool? ?? true,
      kycStatus: json['kycStatus'] as String? ?? 'UNDER_REVIEW',
      telemetry: json['telemetry'] != null
          ? ProfileTelemetry.fromJson(json['telemetry'] as Map<String, dynamic>)
          : ProfileTelemetry.initial(),
    );
  }

  factory PartnerProfile.initial({
    String name = 'Nikhil Pathak',
    String kycStatus = 'APPROVED',
  }) {
    return PartnerProfile(
      partnerId: 'OBPDRV12856',
      fullName: name,
      partnerTypeLabel: 'Driver Partner',
      rating: 4.8,
      ratingTripsCount: 235,
      tierLevel: 'Gold',
      experienceLevel: '2+ Years',
      avatarUrl: '',
      phoneNumber: '',
      email: 'nikhil.pathak@obcrew.com',
      bankAccountMasked: 'Not linked',
      isPersonalInfoVerified: true,
      isDocumentsVerified: true,
      kycStatus: kycStatus,
      telemetry: ProfileTelemetry.initial(),
    );
  }
}

/// 4-Metric Telemetry displayed on the Profile screen
class ProfileTelemetry {
  final String walletBalanceText;
  final int totalTrips;
  final double rating;
  final int completionPercentage;

  const ProfileTelemetry({
    required this.walletBalanceText,
    required this.totalTrips,
    required this.rating,
    required this.completionPercentage,
  });

  ProfileTelemetry copyWith({
    String? walletBalanceText,
    int? totalTrips,
    double? rating,
    int? completionPercentage,
  }) {
    return ProfileTelemetry(
      walletBalanceText: walletBalanceText ?? this.walletBalanceText,
      totalTrips: totalTrips ?? this.totalTrips,
      rating: rating ?? this.rating,
      completionPercentage: completionPercentage ?? this.completionPercentage,
    );
  }

  Map<String, dynamic> toJson() => {
        'walletBalanceText': walletBalanceText,
        'totalTrips': totalTrips,
        'rating': rating,
        'completionPercentage': completionPercentage,
      };

  factory ProfileTelemetry.fromJson(Map<String, dynamic> json) {
    return ProfileTelemetry(
      walletBalanceText: json['walletBalanceText'] as String? ?? '114 Km',
      totalTrips: json['totalTrips'] as int? ?? 28,
      rating: PartnerProfile.parseRating(json['avgRating'] ?? json['rating']),
      completionPercentage: json['completionPercentage'] as int? ?? 100,
    );
  }

  factory ProfileTelemetry.initial() {
    return const ProfileTelemetry(
      walletBalanceText: '114 Km',
      totalTrips: 28,
      rating: 4.8,
      completionPercentage: 100,
    );
  }
}

