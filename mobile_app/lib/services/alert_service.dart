import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/constants.dart';

/// Calls the AI service's `/alert` relay, which pushes an Emergency SOS to the
/// `security_alerts` FCM topic that officers subscribe to.
///
/// Best-effort: failures are swallowed so an SOS is never blocked by the relay
/// (the report itself is already saved to Firestore).
class AlertService {
  AlertService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<bool> raiseSos({
    required String body,
    String? reportId,
    String? location,
  }) async {
    try {
      final http.Response res = await _client
          .post(
            Uri.parse('${AppConfig.aiServiceBaseUrl}/alert'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              if (AppConfig.alertToken.isNotEmpty)
                'X-SCSS-Token': AppConfig.alertToken,
            },
            body: jsonEncode(<String, String>{
              'title': '🚨 Emergency SOS',
              'body': body,
              'reportId': ?reportId,
              'location': ?location,
            }),
          )
          .timeout(const Duration(seconds: 20));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
