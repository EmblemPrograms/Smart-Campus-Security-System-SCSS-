import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/constants.dart';

/// Where a classification came from.
enum AiSource { server, onDevice }

/// Result of classifying a report description.
class AiClassification {
  const AiClassification({
    required this.category,
    required this.confidence,
    required this.source,
  });

  final String category;
  final double confidence;
  final AiSource source;
}

/// Talks to the Python Flask AI microservice (`POST /classify`).
///
/// If the service is unreachable (e.g. not running during a demo), it falls
/// back to a lightweight on-device keyword classifier so the feature still
/// works end-to-end without the backend.
class AiService {
  AiService({http.Client? client, this.baseUrl = AppConfig.aiServiceBaseUrl})
      : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Future<AiClassification> classify(String description) async {
    final String text = description.trim();
    if (text.isEmpty) {
      return const AiClassification(
        category: 'Other',
        confidence: 0,
        source: AiSource.onDevice,
      );
    }

    try {
      final http.Response res = await _client
          .post(
            Uri.parse('$baseUrl/classify'),
            headers: <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(<String, String>{'description': text}),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(res.body) as Map<String, dynamic>;
        final String? category = data['category'] as String?;
        if (category != null) {
          return AiClassification(
            category: category,
            confidence: (data['confidence'] as num?)?.toDouble() ?? 0,
            source: AiSource.server,
          );
        }
      }
    } catch (_) {
      // Fall through to the on-device classifier.
    }

    return _localClassify(text);
  }

  /// Simple keyword-scoring classifier used when the server is unavailable.
  AiClassification _localClassify(String text) {
    final String t = text.toLowerCase();
    String best = 'Other';
    int bestScore = 0;

    _keywords.forEach((String category, List<String> words) {
      final int score =
          words.where((String w) => t.contains(w)).length;
      if (score > bestScore) {
        bestScore = score;
        best = category;
      }
    });

    // Rough confidence: more keyword hits -> higher, capped at 0.9.
    final double confidence = bestScore == 0 ? 0.3 : (0.5 + 0.2 * bestScore).clamp(0.0, 0.9);
    return AiClassification(
      category: best,
      confidence: confidence,
      source: AiSource.onDevice,
    );
  }

  static const Map<String, List<String>> _keywords = <String, List<String>>{
    'Theft': <String>['stole', 'stolen', 'theft', 'took my', 'missing', 'robbed', 'pickpocket'],
    'Assault': <String>['assault', 'attacked', 'punch', 'beat', 'fight', 'hit me', 'violence'],
    'Harassment': <String>['harass', 'stalk', 'threat', 'abuse', 'inappropriate', 'bully', 'unwanted'],
    'Vandalism': <String>['vandal', 'broke', 'broken', 'damage', 'graffiti', 'destroyed', 'smash'],
    'Burglary': <String>['burglar', 'break in', 'broke into', 'forced the door', 'intruder', 'break-in'],
    'Trespassing': <String>['trespass', 'jumped the fence', 'unauthorized', 'without pass', 'restricted'],
    'Suspicious Activity': <String>['suspicious', 'loiter', 'strange', 'unknown man', 'watching', 'secretly'],
    'Fire / Safety Hazard': <String>['fire', 'smoke', 'gas leak', 'burning', 'live wire', 'hazard'],
    'Medical Emergency': <String>['collapsed', 'unconscious', 'seizure', 'bleeding', 'breathing', 'injured', 'emergency'],
  };
}
