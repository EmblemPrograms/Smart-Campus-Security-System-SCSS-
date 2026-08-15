import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/crime_report.dart';
import '../utils/constants.dart';
import 'cloudinary_service.dart';

/// A new report plus the local media files selected by the user, before
/// upload.
class NewReport {
  const NewReport({
    required this.report,
    this.photoFiles = const <File>[],
    this.videoFiles = const <File>[],
  });

  final CrimeReport report;
  final List<File> photoFiles;
  final List<File> videoFiles;
}

/// Abstraction over report persistence. Swap implementations via
/// [ReportRepository.create].
abstract class ReportRepository {
  factory ReportRepository.create() =>
      AppConfig.useFirebase ? FirebaseReportRepository() : DemoReportRepository();

  /// Live stream of the reports submitted by [reporterId].
  Stream<List<CrimeReport>> watchUserReports(String reporterId);

  Future<CrimeReport> submit(NewReport draft);
}

/// In-memory implementation used in demo mode. Seeds a couple of example
/// reports so the "My Reports" screen is not empty.
class DemoReportRepository implements ReportRepository {
  DemoReportRepository() {
    _reports.addAll(_seed());
  }

  final Uuid _uuid = const Uuid();
  final List<CrimeReport> _reports = <CrimeReport>[];
  final StreamController<List<CrimeReport>> _controller =
      StreamController<List<CrimeReport>>.broadcast();

  void _emit() => _controller.add(List<CrimeReport>.unmodifiable(_reports));

  @override
  Stream<List<CrimeReport>> watchUserReports(String reporterId) async* {
    yield List<CrimeReport>.unmodifiable(_reports);
    yield* _controller.stream;
  }

  @override
  Future<CrimeReport> submit(NewReport draft) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final CrimeReport saved = draft.report.copyWith(
      photoUrls: draft.photoFiles.map((File f) => f.path).toList(),
      videoUrls: draft.videoFiles.map((File f) => f.path).toList(),
    );
    _reports.insert(0, saved);
    _emit();
    return saved;
  }

  List<CrimeReport> _seed() {
    final DateTime now = DateTime.now();
    return <CrimeReport>[
      CrimeReport(
        id: _uuid.v4(),
        category: 'Theft',
        description: 'Laptop taken from the second-floor reading room in the library.',
        createdAt: now.subtract(const Duration(hours: 5)),
        reporterId: 'demo',
        reporterName: 'You',
        latitude: 7.7411,
        longitude: 4.4370,
        locationLabel: 'Main Library',
        status: ReportStatus.underInvestigation,
        officerComment: 'CCTV footage is being reviewed. We will update you shortly.',
        aiPredictedCategory: 'Theft',
        aiConfidence: 0.92,
      ),
      CrimeReport(
        id: _uuid.v4(),
        category: 'Suspicious Activity',
        description: 'Unknown person loitering around the female hostel gate at night.',
        createdAt: now.subtract(const Duration(days: 2)),
        reporterId: 'demo',
        reporterName: 'You',
        latitude: 7.7398,
        longitude: 4.4402,
        locationLabel: 'Hostel B Gate',
        status: ReportStatus.resolved,
        officerComment: 'Patrol dispatched. Individual was a delivery rider. No threat.',
        aiPredictedCategory: 'Suspicious Activity',
        aiConfidence: 0.81,
      ),
    ];
  }
}

/// Real Firestore implementation. Report metadata lives in Firestore; photo and
/// video evidence is uploaded to Cloudinary (see [CloudinaryService]).
class FirebaseReportRepository implements ReportRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final CloudinaryService _cloud = CloudinaryService();
  final Uuid _uuid = const Uuid();

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(Collections.crimeReports);

  @override
  Stream<List<CrimeReport>> watchUserReports(String reporterId) {
    return _col
        .where('reporterId', isEqualTo: reporterId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                CrimeReport.fromMap(d.id, d.data()))
            .toList());
  }

  @override
  Future<CrimeReport> submit(NewReport draft) async {
    final String id = _uuid.v4();
    final List<String> photoUrls =
        await _cloud.uploadAll(draft.photoFiles, isVideo: false);
    final List<String> videoUrls =
        await _cloud.uploadAll(draft.videoFiles, isVideo: true);

    final CrimeReport report = draft.report.copyWith(
      photoUrls: photoUrls,
      videoUrls: videoUrls,
    );
    await _col.doc(id).set(report.toMap());
    return report;
  }
}
