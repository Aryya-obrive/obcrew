/// Domain models representing the authentication data structures for OBCREW.
library;

class AuthUser {
  final String id;
  final String? firebaseUid;
  final String phoneNumber;
  final String? email;
  final String firstName;
  final String? lastName;
  final String? profileImage;
  final String? city;
  final String role; // "DRIVER", "MECHANIC", "CUSTOMER"
  final bool isActive;
  final String kycStatus; // "DRAFT", "PENDING", "VERIFIED", "REJECTED"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AuthUser({
    required this.id,
    this.firebaseUid,
    required this.phoneNumber,
    this.email,
    this.firstName = 'User',
    this.lastName,
    this.profileImage,
    this.city,
    required this.role,
    this.isActive = true,
    this.kycStatus = 'DRAFT',
    this.createdAt,
    this.updatedAt,
  });

  String get fullName {
    if (lastName == null || lastName!.trim().isEmpty) {
      return firstName;
    }
    return '$firstName $lastName'.trim();
  }

  bool get isDriver => role.toUpperCase() == 'DRIVER';
  bool get isMechanic => role.toUpperCase() == 'MECHANIC';
  bool get isKycVerified =>
      kycStatus.toUpperCase() == 'VERIFIED' ||
      kycStatus.toUpperCase() == 'APPROVED';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String? ?? '',
      firebaseUid: json['firebaseUid'] as String?,
      phoneNumber: json['phoneNumber'] as String? ?? '',
      email: json['email'] as String?,
      firstName: json['firstName'] as String? ?? 'User',
      lastName: json['lastName'] as String?,
      profileImage: json['profileImage'] as String?,
      city: json['city'] as String?,
      role: (json['role'] as String? ?? 'DRIVER').toUpperCase(),
      isActive: json['isActive'] as bool? ?? true,
      kycStatus: (json['kycStatus'] as String? ?? 'DRAFT').toUpperCase(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  /// Parses the response from GET /crew/profile/me
  factory AuthUser.fromCrewProfileJson(
    Map<String, dynamic> json, {
    String? defaultPhone,
  }) {
    final userMap = json['user'] as Map<String, dynamic>? ?? {};
    final rawFirst = (userMap['firstName'] as String?)?.trim();
    return AuthUser(
      id: (json['userId'] ?? json['id'] ?? '') as String,
      phoneNumber:
          (userMap['phoneNumber'] as String?)?.trim() ?? defaultPhone ?? '',
      email: userMap['email'] as String?,
      firstName: (rawFirst != null && rawFirst.isNotEmpty) ? rawFirst : 'User',
      lastName: userMap['lastName'] as String?,
      profileImage:
          (json['profilePhotoUrl'] ?? userMap['profileImage']) as String?,
      city: (userMap['city'] ?? json['city']) as String?,
      role: ((json['serviceType'] ?? json['role'] ?? 'DRIVER') as String)
          .toUpperCase(),
      isActive: json['isActive'] as bool? ?? true,
      kycStatus: ((json['kycStatus'] ?? 'DRAFT') as String).toUpperCase(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firebaseUid': firebaseUid,
      'phoneNumber': phoneNumber,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'profileImage': profileImage,
      'city': city,
      'role': role,
      'isActive': isActive,
      'kycStatus': kycStatus,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  AuthUser copyWith({
    String? id,
    String? firebaseUid,
    String? phoneNumber,
    String? email,
    String? firstName,
    String? lastName,
    String? profileImage,
    String? city,
    String? role,
    bool? isActive,
    String? kycStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AuthUser(
      id: id ?? this.id,
      firebaseUid: firebaseUid ?? this.firebaseUid,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      profileImage: profileImage ?? this.profileImage,
      city: city ?? this.city,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      kycStatus: kycStatus ?? this.kycStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class AuthTokens {
  final String accessToken;
  final String refreshToken;

  const AuthTokens({required this.accessToken, required this.refreshToken});

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'accessToken': accessToken, 'refreshToken': refreshToken};
  }
}

class LoginResponse {
  final bool success;
  final String message;
  final AuthTokens tokens;
  final AuthUser user;

  const LoginResponse({
    required this.success,
    required this.message,
    required this.tokens,
    required this.user,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final tokens = AuthTokens(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
    );

    final userJson = json['user'] as Map<String, dynamic>? ?? {};
    final user = AuthUser.fromJson(userJson);

    return LoginResponse(
      success: json['success'] as bool? ?? true,
      message: json['message'] as String? ?? 'Login successful.',
      tokens: tokens,
      user: user,
    );
  }
}

class AuthException implements Exception {
  final String message;
  final int? statusCode;

  const AuthException(this.message, {this.statusCode});

  @override
  String toString() => 'AuthException: $message (code: $statusCode)';
}
