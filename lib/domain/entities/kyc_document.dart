import 'package:flutter/material.dart';

/// Represents a KYC document item required for Driver or Mechanic partner verification.
class KycDocument {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final String backendDocType; // AADHAAR, PAN, DRIVING_LICENSE, etc.
  final bool isRequired;
  final bool isUploaded;
  final bool isUploading;
  final String? uploadedFileName;
  final String? localFilePath;
  final String? remoteUrl;
  final String? status; // PENDING, ACCEPTED, REJECTED, ACTION_REQUIRED
  final String? rejectionReason;
  final String? uploadError;

  const KycDocument({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.backendDocType,
    this.isRequired = true,
    this.isUploaded = false,
    this.isUploading = false,
    this.uploadedFileName,
    this.localFilePath,
    this.remoteUrl,
    this.status,
    this.rejectionReason,
    this.uploadError,
  });

  bool get isRejected {
    final s = (status ?? '').trim().toUpperCase();
    return s == 'REJECTED' || s == 'ACTION_REQUIRED';
  }

  bool get isAccepted => (status ?? '').trim().toUpperCase() == 'ACCEPTED';

  KycDocument copyWith({
    bool? isUploaded,
    bool? isUploading,
    String? uploadedFileName,
    String? localFilePath,
    String? remoteUrl,
    String? status,
    String? rejectionReason,
    String? uploadError,
    bool clearUploadError = false,
    bool clearReviewStatus = false,
  }) {
    return KycDocument(
      id: id,
      title: title,
      subtitle: subtitle,
      icon: icon,
      backendDocType: backendDocType,
      isRequired: isRequired,
      isUploaded: isUploaded ?? this.isUploaded,
      isUploading: isUploading ?? this.isUploading,
      uploadedFileName: uploadedFileName ?? this.uploadedFileName,
      localFilePath: localFilePath ?? this.localFilePath,
      remoteUrl: remoteUrl ?? this.remoteUrl,
      status: clearReviewStatus ? null : (status ?? this.status),
      rejectionReason:
          clearReviewStatus ? null : (rejectionReason ?? this.rejectionReason),
      uploadError: clearUploadError ? null : (uploadError ?? this.uploadError),
    );
  }
}
