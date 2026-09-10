import 'package:flutter/material.dart';

class KycDocument {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isRequired;
  final bool isUploaded;
  final String? uploadedFileName;

  const KycDocument({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isRequired = true,
    this.isUploaded = false,
    this.uploadedFileName,
  });

  KycDocument copyWith({
    bool? isUploaded,
    String? uploadedFileName,
  }) {
    return KycDocument(
      id: id,
      title: title,
      subtitle: subtitle,
      icon: icon,
      isRequired: isRequired,
      isUploaded: isUploaded ?? this.isUploaded,
      uploadedFileName: uploadedFileName ?? this.uploadedFileName,
    );
  }
}
