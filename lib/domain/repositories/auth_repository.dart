import '../entities/auth/auth_models.dart';

/// Contract defining authentication operations for OBCREW.
abstract class AuthRepository {
  /// Authenticates a partner with mobile number and selected portal role.
  Future<LoginResponse> loginWithMobile({
    required String phoneNumber,
    required String targetRole, // "DRIVER" or "MECHANIC"
  });

  /// Dispatches a 6-digit verification code to the partner's WhatsApp number.
  Future<bool> sendWhatsAppOtp({
    required String phoneNumber,
    String? targetRole, // Optional: "DRIVER" or "MECHANIC"
  });

  /// Verifies the 6-digit WhatsApp OTP and authenticates the partner session.
  Future<LoginResponse> verifyWhatsAppOtp({
    required String phoneNumber,
    required String otp,
    String? targetRole, // Optional: "DRIVER" or "MECHANIC"
  });

  /// Retrieves the currently persisted JWT access token from secure storage.
  Future<String?> getSavedAccessToken();

  /// Retrieves the currently persisted JWT refresh token from secure storage.
  Future<String?> getSavedRefreshToken();

  /// Retrieves the currently persisted user profile from secure storage.
  Future<AuthUser?> getSavedUser();

  /// Checks if an active authenticated session exists.
  Future<bool> isAuthenticated();

  /// Refreshes the short-lived access token using POST /auth/refresh.
  Future<AuthTokens?> refreshToken();

  /// Fetches the live authenticated partner profile from GET /crew/profile/me.
  Future<AuthUser?> getCrewProfile();

  /// Fetches the authenticated user's base profile from GET /profile.
  Future<AuthUser?> getBaseProfile();

  /// Fetches the current profile photo URL from GET /profile/photo.
  Future<String?> getProfilePhotoUrl();

  /// Uploads/replaces the profile photo via PATCH /profile/photo.
  Future<String?> uploadProfilePhoto(String filePath);

  /// Deletes the current profile photo via DELETE /profile/photo.
  Future<bool> deleteProfilePhoto();

  /// Initializes the partner crew profile role via POST /crew/profile.
  Future<bool> initCrewProfile({required String serviceType});

  /// Updates profile details (Full Name, City, Email, Role) on the cloud server.
  Future<bool> updateBasicInfo({
    required String fullName,
    required String city,
    required String email,
    required String serviceType,
    String? phoneNumber,
  });

  /// Requests an OTP to change personal phone number (POST /profile/phone/send-otp).
  Future<bool> sendProfilePhoneOtp({
    required String newPhoneNumber,
    String channel = 'WHATSAPP',
  });

  /// Verifies OTP / Firebase token and updates personal phone (PATCH /profile/phone).
  Future<bool> updateProfilePhone({
    required String newPhoneNumber,
    required String channel,
    String? otp,
    String? firebaseIdToken,
  });

  /// Requests a Brevo Email OTP to change personal email (POST /profile/email/send-otp).
  Future<bool> sendProfileEmailOtp({required String newEmail});

  /// Verifies Brevo Email OTP and updates personal email (PATCH /profile/email).
  Future<bool> updateProfileEmail({
    required String newEmail,
    required String otp,
  });

  /// Returns decoded JWT payload from GET /users/me.
  Future<Map<String, dynamic>?> getCurrentJwtUser();

  /// Checks connectivity on GET /health/live and GET /health/maps-service.
  Future<Map<String, bool>> checkBackendHealth();

  /// Signs in with Google + Firebase and returns the Firebase ID token without
  /// exchanging it with the backend yet (allowing role selection first).
  Future<String> authenticateGoogleWithFirebase();

  /// Signs in (or registers when [allowRegistration] is true) with Email + Password
  /// in Firebase and returns the Firebase ID token without exchanging it with the backend yet.
  Future<String> authenticateEmailWithFirebase({
    required String email,
    required String password,
    bool allowRegistration = false,
  });

  /// Checks whether an existing OBCREW partner (`CrewProfile`) already exists for
  /// a verified [firebaseIdToken] without forcing a role or creating a crew profile.
  /// Returns the existing [AuthUser] (persisting the session) if found, or `null`
  /// if no crew profile exists yet.
  Future<AuthUser?> probeExistingCrewWithFirebaseToken({
    required String firebaseIdToken,
  });

  /// Exchanges a previously obtained Firebase ID token and selected role
  /// (`DRIVER` or `MECHANIC`) with backend `POST /auth/login`.
  Future<LoginResponse> loginWithFirebaseToken({
    required String firebaseIdToken,
    required String targetRole,
  });

  /// Authenticates using a Google Account via Google Sign-In and Firebase.
  Future<LoginResponse> loginWithGoogle({
    String? targetRole, // Optional: "DRIVER" or "MECHANIC"
  });

  /// Authenticates using Email and Password via Firebase.
  Future<LoginResponse> loginWithEmailPassword({
    required String email,
    required String password,
    String? targetRole, // Optional: "DRIVER" or "MECHANIC"
  });

  /// Sends a 6-digit SMS OTP using Firebase Phone Auth.
  Future<void> sendFirebasePhoneOtp({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(String errorMessage) onError,
    void Function(LoginResponse response)? onAutoVerified,
    String? targetRole,
  });

  /// Verifies the Firebase Phone SMS OTP code.
  Future<LoginResponse> verifyFirebasePhoneOtp({
    required String verificationId,
    required String smsCode,
    String? targetRole,
    required String phoneNumber,
  });

  /// Logs out the user by notifying POST /auth/logout and clearing storage.
  Future<void> logout();
}
