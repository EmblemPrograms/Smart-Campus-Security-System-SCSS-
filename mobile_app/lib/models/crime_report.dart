/// Lifecycle status of a submitted report.
enum ReportStatus { received, underInvestigation, resolved, dismissed }

extension ReportStatusX on ReportStatus {
  String get label {
    switch (this) {
      case ReportStatus.received:
        return 'Report Received';
      case ReportStatus.underInvestigation:
        return 'Under Investigation';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.dismissed:
        return 'Dismissed';
    }
  }

  static ReportStatus fromString(String? value) {
    return ReportStatus.values.firstWhere(
      (ReportStatus s) => s.name == value,
      orElse: () => ReportStatus.received,
    );
  }
}

/// A single crime/incident report submitted from the mobile app and stored in
/// the `crime_reports` collection.
class CrimeReport {
  const CrimeReport({
    required this.id,
    required this.category,
    required this.description,
    required this.createdAt,
    this.reporterId,
    this.reporterName,
    this.isAnonymous = false,
    this.isEmergency = false,
    this.latitude,
    this.longitude,
    this.locationLabel,
    this.photoUrls = const <String>[],
    this.videoUrls = const <String>[],
    this.status = ReportStatus.received,
    this.officerComment,
    this.assignedOfficer,
    this.aiConfidence,
    this.aiPredictedCategory,
  });

  final String id;
  final String category;
  final String description;
  final DateTime createdAt;

  /// Null when the report is anonymous.
  final String? reporterId;
  final String? reporterName;
  final bool isAnonymous;

  /// True for Emergency SOS reports, so the Security Unit can prioritise them.
  final bool isEmergency;

  final double? latitude;
  final double? longitude;
  final String? locationLabel;

  final List<String> photoUrls;
  final List<String> videoUrls;

  final ReportStatus status;
  final String? officerComment;
  final String? assignedOfficer;

  /// Populated by the Flask AI service.
  final double? aiConfidence;
  final String? aiPredictedCategory;

  bool get hasLocation => latitude != null && longitude != null;
  bool get hasMedia => photoUrls.isNotEmpty || videoUrls.isNotEmpty;

  CrimeReport copyWith({
    ReportStatus? status,
    String? officerComment,
    String? assignedOfficer,
    double? aiConfidence,
    String? aiPredictedCategory,
    List<String>? photoUrls,
    List<String>? videoUrls,
  }) {
    return CrimeReport(
      id: id,
      category: category,
      description: description,
      createdAt: createdAt,
      reporterId: reporterId,
      reporterName: reporterName,
      isAnonymous: isAnonymous,
      latitude: latitude,
      longitude: longitude,
      locationLabel: locationLabel,
      photoUrls: photoUrls ?? this.photoUrls,
      videoUrls: videoUrls ?? this.videoUrls,
      status: status ?? this.status,
      officerComment: officerComment ?? this.officerComment,
      assignedOfficer: assignedOfficer ?? this.assignedOfficer,
      aiConfidence: aiConfidence ?? this.aiConfidence,
      aiPredictedCategory: aiPredictedCategory ?? this.aiPredictedCategory,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'category': category,
        'description': description,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'reporterId': reporterId,
        'reporterName': reporterName,
        'isAnonymous': isAnonymous,
        'isEmergency': isEmergency,
        'latitude': latitude,
        'longitude': longitude,
        'locationLabel': locationLabel,
        'photoUrls': photoUrls,
        'videoUrls': videoUrls,
        'status': status.name,
        'officerComment': officerComment,
        'assignedOfficer': assignedOfficer,
        'aiConfidence': aiConfidence,
        'aiPredictedCategory': aiPredictedCategory,
      };

  factory CrimeReport.fromMap(String id, Map<String, dynamic> map) {
    return CrimeReport(
      id: id,
      category: map['category'] as String? ?? 'Other',
      description: map['description'] as String? ?? '',
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.fromMillisecondsSinceEpoch(0),
      reporterId: map['reporterId'] as String?,
      reporterName: map['reporterName'] as String?,
      isAnonymous: map['isAnonymous'] as bool? ?? false,
      isEmergency: map['isEmergency'] as bool? ?? false,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      locationLabel: map['locationLabel'] as String?,
      photoUrls: (map['photoUrls'] as List<dynamic>?)?.cast<String>() ?? const <String>[],
      videoUrls: (map['videoUrls'] as List<dynamic>?)?.cast<String>() ?? const <String>[],
      status: ReportStatusX.fromString(map['status'] as String?),
      officerComment: map['officerComment'] as String?,
      assignedOfficer: map['assignedOfficer'] as String?,
      aiConfidence: (map['aiConfidence'] as num?)?.toDouble(),
      aiPredictedCategory: map['aiPredictedCategory'] as String?,
    );
  }
}
