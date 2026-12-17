import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/http_kyc_repository.dart';
import '../domain/entities/auth/auth_models.dart';
import '../domain/entities/bank_details.dart';
import '../domain/entities/kyc_document.dart';
import '../domain/entities/partner_type.dart';
import '../domain/repositories/kyc_repository.dart';
import '../domain/services/image_picker_service.dart';
import 'auth_provider.dart';

class KycState {
  final List<KycDocument> documents;
  final BankDetails? bankDetails;
  final bool isSubmitting;
  final String? activeUploadingDocId;
  final String? kycStatus;
  final String? overallRejectionReason;
  final String? errorMessage;
  final String? successMessage;

  const KycState({
    this.documents = const [],
    this.bankDetails,
    this.isSubmitting = false,
    this.activeUploadingDocId,
    this.kycStatus,
    this.overallRejectionReason,
    this.errorMessage,
    this.successMessage,
  });

  bool get allRequiredUploaded =>
      documents.where((d) => d.isRequired).every((d) => d.isUploaded && !d.isRejected);

  bool get hasRejectedDocuments => documents.any((d) => d.isRejected);

  int get uploadedCount =>
      documents.where((d) => d.isUploaded && !d.isRejected).length;
  int get totalCount => documents.length;

  KycState copyWith({
    List<KycDocument>? documents,
    BankDetails? bankDetails,
    bool? isSubmitting,
    String? activeUploadingDocId,
    String? kycStatus,
    String? overallRejectionReason,
    String? errorMessage,
    String? successMessage,
    bool clearActiveUploading = false,
    bool clearErrors = false,
  }) {
    return KycState(
      documents: documents ?? this.documents,
      bankDetails: bankDetails ?? this.bankDetails,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      activeUploadingDocId: clearActiveUploading
          ? null
          : (activeUploadingDocId ?? this.activeUploadingDocId),
      kycStatus: kycStatus ?? this.kycStatus,
      overallRejectionReason:
          overallRejectionReason ?? this.overallRejectionReason,
      errorMessage: clearErrors ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearErrors ? null : (successMessage ?? this.successMessage),
    );
  }
}

final kycRepositoryProvider = Provider<KycRepository>((ref) {
  final authRepo = ref.read(authRepositoryProvider);
  return HttpKycRepository(authRepository: authRepo);
});

class KycNotifier extends Notifier<KycState> {
  PartnerType? _initializedForRole;
  String? _initializedUserId;

  @override
  KycState build() {
    return const KycState();
  }

  /// Configures the document list according to Driver or Mechanic requirements.
  /// Rebuilds whenever the active user or selected partner role changes.
  void initialize(PartnerType partnerType) {
    final currentUserId = ref.read(authNotifierProvider).user?.id.trim() ?? '';
    if (state.documents.isNotEmpty &&
        _initializedForRole == partnerType &&
        _initializedUserId == currentUserId) {
      syncFromBackend();
      return;
    }

    _initializedForRole = partnerType;
    _initializedUserId = currentUserId;

    if (partnerType == PartnerType.mechanic) {
      state = KycState(
        documents: [
          const KycDocument(
            id: 'aadhaar',
            title: 'Aadhaar card',
            subtitle: 'Upload front & back side',
            icon: Icons.credit_card_rounded,
            backendDocType: 'AADHAAR',
          ),
          const KycDocument(
            id: 'pan',
            title: 'Pan card',
            subtitle: 'Upload front & back side',
            icon: Icons.credit_card_rounded,
            backendDocType: 'PAN',
          ),
          const KycDocument(
            id: 'skill',
            title: 'Skill Certificate',
            subtitle: 'Automotive or trade skill qualification',
            icon: Icons.build_circle_rounded,
            backendDocType: 'SKILL_CERTIFICATE',
          ),
          const KycDocument(
            id: 'workshop',
            title: 'Workshop Registration',
            subtitle: 'Garage or commercial trade license',
            icon: Icons.storefront_rounded,
            backendDocType: 'WORKSHOP_REGISTRATION',
          ),
          const KycDocument(
            id: 'bank',
            title: 'Bank Account',
            subtitle: 'Upload cancelled cheque / passbook',
            icon: Icons.account_balance_rounded,
            backendDocType: 'BANK_PASSBOOK',
          ),
          const KycDocument(
            id: 'photo',
            title: 'Profile Photo',
            subtitle: 'Upload a clear profile photo',
            icon: Icons.person_rounded,
            backendDocType: 'PROFILE_PHOTO',
          ),
        ],
      );
    } else {
      // Driver partner documents
      state = KycState(
        documents: [
          const KycDocument(
            id: 'aadhaar',
            title: 'Aadhaar card',
            subtitle: 'Upload front & back side',
            icon: Icons.credit_card_rounded,
            backendDocType: 'AADHAAR',
          ),
          const KycDocument(
            id: 'pan',
            title: 'Pan card',
            subtitle: 'Upload front & back side',
            icon: Icons.credit_card_rounded,
            backendDocType: 'PAN',
          ),
          const KycDocument(
            id: 'license',
            title: 'Driving License',
            subtitle: 'Upload valid driving license',
            icon: Icons.directions_car_filled_rounded,
            backendDocType: 'DRIVING_LICENSE',
          ),
          const KycDocument(
            id: 'bank',
            title: 'Bank Account',
            subtitle: 'Upload cancelled cheque / passbook',
            icon: Icons.account_balance_rounded,
            backendDocType: 'BANK_PASSBOOK',
          ),
          const KycDocument(
            id: 'photo',
            title: 'Profile Photo',
            subtitle: 'Upload a clear profile photo',
            icon: Icons.person_rounded,
            backendDocType: 'PROFILE_PHOTO',
          ),
        ],
      );
    }

    syncFromBackend();
  }

  /// Syncs already-uploaded documents from live backend GET /crew/profile/me.
  Future<void> syncFromBackend() async {
    try {
      final repo = ref.read(kycRepositoryProvider);
      final profile = await repo.getKycProfile();
      if (profile == null) return;

      final serverKycStatus = profile['kycStatus']?.toString().trim().toUpperCase();
      final serverRejection = profile['rejectionReason']?.toString().trim();

      final docMetaByType = <String, Map<String, dynamic>>{};
      final docsList = profile['documents'];
      if (docsList is List) {
        for (final item in docsList) {
          if (item is Map && item['docType'] != null) {
            final key = item['docType'].toString().trim().toUpperCase();
            docMetaByType[key] = Map<String, dynamic>.from(item);
          }
        }
      }
      final rejectedList = profile['rejectedDocuments'];
      if (rejectedList is List) {
        for (final item in rejectedList) {
          if (item is Map && item['docType'] != null) {
            final key = item['docType'].toString().trim().toUpperCase();
            docMetaByType[key] = Map<String, dynamic>.from(item);
          }
        }
      }
      if (docMetaByType.isNotEmpty) {

        final updated = state.documents.map((d) {
          final meta = docMetaByType[d.backendDocType.toUpperCase()];
          if (meta != null) {
            final docStatus =
                (meta['status'] ?? meta['reviewStatus'])?.toString().trim().toUpperCase();
            final docReason = meta['rejectionReason']?.toString().trim();
            final isDocRejected =
                docStatus == 'REJECTED' || docStatus == 'ACTION_REQUIRED';
            return d.copyWith(
              isUploaded: !isDocRejected,
              uploadedFileName: isDocRejected
                  ? null
                  : '${d.title.toLowerCase().replaceAll(' ', '_')}.jpg',
              remoteUrl: (meta['fileUrl'] ?? meta['url'])?.toString(),
              status: docStatus,
              rejectionReason:
                  (docReason != null && docReason.isNotEmpty) ? docReason : null,
            );
          }
          return d;
        }).toList();

        state = state.copyWith(
          documents: updated,
          kycStatus: serverKycStatus,
          overallRejectionReason:
              (serverRejection != null && serverRejection.isNotEmpty)
                  ? serverRejection
                  : null,
        );
      } else if (serverKycStatus != null || serverRejection != null) {
        state = state.copyWith(
          kycStatus: serverKycStatus,
          overallRejectionReason:
              (serverRejection != null && serverRejection.isNotEmpty)
                  ? serverRejection
                  : null,
        );
      }
    } catch (_) {}
  }

  /// Picks an image from camera or gallery and uploads it to the backend.
  Future<bool> pickAndUploadDocument(
    KycDocument doc, {
    required bool fromCamera,
  }) async {
    final picker = ref.read(imagePickerServiceProvider);
    final filePath = fromCamera
        ? await picker.pickFromCamera()
        : await picker.pickFromGallery();

    if (filePath == null || filePath.isEmpty) return false;

    // Mark uploading in state
    state = state.copyWith(
      activeUploadingDocId: doc.id,
      clearErrors: true,
      documents: state.documents.map((d) {
        if (d.id == doc.id) {
          return d.copyWith(isUploading: true, clearUploadError: true);
        }
        return d;
      }).toList(),
    );

    try {
      final repo = ref.read(kycRepositoryProvider);
      final success = await repo.uploadDocument(
        filePath: filePath,
        docType: doc.backendDocType,
      );

      final fileName = File(filePath).uri.pathSegments.last;

      if (success) {
        state = state.copyWith(
          clearActiveUploading: true,
          successMessage: '${doc.title} uploaded successfully!',
          documents: state.documents.map((d) {
            if (d.id == doc.id) {
              return d.copyWith(
                isUploaded: true,
                isUploading: false,
                localFilePath: filePath,
                uploadedFileName: fileName,
                clearUploadError: true,
                clearReviewStatus: true,
              );
            }
            return d;
          }).toList(),
        );
        return true;
      }

      state = state.copyWith(
        clearActiveUploading: true,
        errorMessage: 'Failed to upload ${doc.title}. Please try again.',
        documents: state.documents.map((d) {
          if (d.id == doc.id) {
            return d.copyWith(
              isUploading: false,
              uploadError: 'Upload failed. Tap to retry.',
            );
          }
          return d;
        }).toList(),
      );
      return false;
    } on AuthException catch (e) {
      state = state.copyWith(
        clearActiveUploading: true,
        errorMessage: e.message,
        documents: state.documents.map((d) {
          if (d.id == doc.id) {
            return d.copyWith(
              isUploading: false,
              uploadError: e.message,
            );
          }
          return d;
        }).toList(),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        clearActiveUploading: true,
        errorMessage: 'Upload failed: $e',
        documents: state.documents.map((d) {
          if (d.id == doc.id) {
            return d.copyWith(
              isUploading: false,
              uploadError: 'Upload failed',
            );
          }
          return d;
        }).toList(),
      );
      return false;
    }
  }

  /// Submits partner bank account details to POST /crew/bank-details,
  /// and optionally uploads the passbook/cheque document file.
  Future<bool> submitBankDetails(
    BankDetails details, {
    String? chequeFilePath,
  }) async {
    state = state.copyWith(isSubmitting: true, clearErrors: true);

    try {
      final repo = ref.read(kycRepositoryProvider);
      final success = await repo.updateBankDetails(details);

      if (!success) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: 'Could not save bank details. Please check IFSC and Account number.',
        );
        return false;
      }

      // If passbook/cheque image provided, also upload it as BANK_PASSBOOK
      if (chequeFilePath != null && chequeFilePath.isNotEmpty) {
        try {
          await repo.uploadDocument(
            filePath: chequeFilePath,
            docType: 'BANK_PASSBOOK',
          );
        } catch (_) {}
      }

      final fileName = chequeFilePath != null
          ? File(chequeFilePath).uri.pathSegments.last
          : 'bank_verified.pdf';

      // Update bank document state
      state = state.copyWith(
        isSubmitting: false,
        bankDetails: details,
        successMessage: 'Bank details saved successfully!',
        documents: state.documents.map((d) {
          if (d.id == 'bank') {
            return d.copyWith(
              isUploaded: true,
              isUploading: false,
              uploadedFileName: fileName,
              localFilePath: chequeFilePath,
            );
          }
          return d;
        }).toList(),
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: 'Failed to save bank details: $e');
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(clearErrors: true);
  }
}

final kycNotifierProvider =
    NotifierProvider<KycNotifier, KycState>(KycNotifier.new);
