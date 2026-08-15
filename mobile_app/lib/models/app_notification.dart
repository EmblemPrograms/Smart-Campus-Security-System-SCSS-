import 'package:flutter/material.dart';

import '../utils/app_icons.dart';

/// Category of a notification, used to pick an icon/colour.
enum NotificationType {
  reportReceived,
  underInvestigation,
  securityAlert,
  emergency,
  announcement,
}

extension NotificationTypeX on NotificationType {
  String get label {
    switch (this) {
      case NotificationType.reportReceived:
        return 'Report Received';
      case NotificationType.underInvestigation:
        return 'Under Investigation';
      case NotificationType.securityAlert:
        return 'Security Alert';
      case NotificationType.emergency:
        return 'Emergency';
      case NotificationType.announcement:
        return 'Announcement';
    }
  }

  IconData get icon {
    switch (this) {
      case NotificationType.reportReceived:
        return AppIcons.notifReceived;
      case NotificationType.underInvestigation:
        return AppIcons.notifInvestigating;
      case NotificationType.securityAlert:
        return AppIcons.notifAlert;
      case NotificationType.emergency:
        return AppIcons.notifEmergency;
      case NotificationType.announcement:
        return AppIcons.announcement;
    }
  }

  static NotificationType fromString(String? value) {
    return NotificationType.values.firstWhere(
      (NotificationType t) => t.name == value,
      orElse: () => NotificationType.announcement,
    );
  }
}

/// A notification stored in the `notifications` collection.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.read = false,
    this.relatedReportId,
  });

  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime createdAt;
  final bool read;
  final String? relatedReportId;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        title: title,
        body: body,
        type: type,
        createdAt: createdAt,
        read: read ?? this.read,
        relatedReportId: relatedReportId,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'title': title,
        'body': body,
        'type': type.name,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'read': read,
        'relatedReportId': relatedReportId,
      };

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    return AppNotification(
      id: id,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      type: NotificationTypeX.fromString(map['type'] as String?),
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      read: map['read'] as bool? ?? false,
      relatedReportId: map['relatedReportId'] as String?,
    );
  }
}
