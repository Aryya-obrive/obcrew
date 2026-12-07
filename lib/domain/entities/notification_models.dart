import 'package:flutter/material.dart';

enum NotificationCategory {
  all,
  updates,
  offers,
}

enum NotificationType {
  incentive,
  serviceArea,
  specialOffer,
  helpCenter,
  newFeature,
  rating,
  system,
  general,
}

class AppNotification {
  final String id;
  final String title;
  final String description;
  final String timeAgo;
  final NotificationCategory category;
  final NotificationType type;
  final bool isRead;
  final String? deepLink;
  final IconData? customIcon;

  const AppNotification({
    required this.id,
    required this.title,
    required this.description,
    required this.timeAgo,
    required this.category,
    required this.type,
    this.isRead = false,
    this.deepLink,
    this.customIcon,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? json['category'] ?? 'GENERAL')
        .toString()
        .toUpperCase();
    final createdAtStr = json['createdAt']?.toString();
    final createdAt =
        createdAtStr != null ? DateTime.tryParse(createdAtStr) : null;

    return AppNotification(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Notice').toString(),
      description: (json['body'] ??
              json['message'] ??
              json['description'] ??
              '')
          .toString(),
      timeAgo: _formatTimeAgo(createdAt),
      category: _mapCategory(rawType),
      type: _mapType(rawType),
      isRead: json['isRead'] == true || json['read'] == true,
      deepLink: json['deepLink'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'timeAgo': timeAgo,
      'category': category.name,
      'type': type.name,
      'isRead': isRead,
      'deepLink': deepLink,
    };
  }

  static String _formatTimeAgo(DateTime? date) {
    if (date == null) return 'Recently';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }

  static NotificationCategory _mapCategory(String type) {
    if (type.contains('OFFER') ||
        type.contains('INCENTIVE') ||
        type.contains('PROMO')) {
      return NotificationCategory.offers;
    }
    if (type.contains('UPDATE') ||
        type.contains('FEATURE') ||
        type.contains('DUTY')) {
      return NotificationCategory.updates;
    }
    return NotificationCategory.all;
  }

  static NotificationType _mapType(String type) {
    if (type.contains('INCENTIVE')) return NotificationType.incentive;
    if (type.contains('OFFER')) return NotificationType.specialOffer;
    if (type.contains('FEATURE')) return NotificationType.newFeature;
    if (type.contains('RATING')) return NotificationType.rating;
    if (type.contains('SYSTEM') || type.contains('DUTY')) {
      return NotificationType.system;
    }
    return NotificationType.general;
  }

  AppNotification copyWith({
    String? id,
    String? title,
    String? description,
    String? timeAgo,
    NotificationCategory? category,
    NotificationType? type,
    bool? isRead,
    String? deepLink,
    IconData? customIcon,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      timeAgo: timeAgo ?? this.timeAgo,
      category: category ?? this.category,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      deepLink: deepLink ?? this.deepLink,
      customIcon: customIcon ?? this.customIcon,
    );
  }
}
