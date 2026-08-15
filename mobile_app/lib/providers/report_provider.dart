import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/crime_report.dart';
import '../services/ai_service.dart';
import '../services/location_service.dart';
import '../services/report_repository.dart';

/// Manages the list of the current user's reports and the submission flow.
class ReportProvider extends ChangeNotifier {
  ReportProvider({
    ReportRepository? repository,
    LocationService? locationService,
    AiService? aiService,
  })  : _repo = repository ?? ReportRepository.create(),
        _location = locationService ?? LocationService(),
        _ai = aiService ?? AiService();

  final ReportRepository _repo;
  final LocationService _location;
  final AiService _ai;
  final Uuid _uuid = const Uuid();

  List<CrimeReport> _reports = <CrimeReport>[];
  bool _submitting = false;
  String? _error;

  List<CrimeReport> get reports => _reports;
  bool get isSubmitting => _submitting;
  String? get error => _error;

  Stream<List<CrimeReport>> bind(String reporterId) {
    final Stream<List<CrimeReport>> stream = _repo.watchUserReports(reporterId);
    stream.listen((List<CrimeReport> data) {
      _reports = data;
      notifyListeners();
    });
    return stream;
  }

  Future<LocationResult> fetchLocation() => _location.getCurrentLocation();

  /// Classify a description via the AI service (with on-device fallback).
  Future<AiClassification> classify(String description) =>
      _ai.classify(description);

  Future<CrimeReport?> submit({
    required String category,
    required String description,
    required bool isAnonymous,
    bool isEmergency = false,
    String? reporterId,
    String? reporterName,
    double? latitude,
    double? longitude,
    String? locationLabel,
    String? aiPredictedCategory,
    double? aiConfidence,
    List<File> photos = const <File>[],
    List<File> videos = const <File>[],
  }) async {
    _submitting = true;
    _error = null;
    notifyListeners();
    try {
      final CrimeReport draft = CrimeReport(
        id: _uuid.v4(),
        category: category,
        description: description.trim(),
        createdAt: DateTime.now(),
        isAnonymous: isAnonymous,
        isEmergency: isEmergency,
        // Keep reporterId so the reporter can still track their own report in
        // "My Reports". The name is dropped for anonymous reports so officers
        // and the dashboard only ever see "Anonymous".
        reporterId: reporterId,
        reporterName: isAnonymous ? null : reporterName,
        latitude: latitude,
        longitude: longitude,
        locationLabel: locationLabel,
        aiPredictedCategory: aiPredictedCategory,
        aiConfidence: aiConfidence,
      );
      final CrimeReport saved = await _repo.submit(NewReport(
        report: draft,
        photoFiles: photos,
        videoFiles: videos,
      ));
      return saved;
    } catch (e) {
      _error = 'Failed to submit report. Please try again.';
      return null;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }
}
