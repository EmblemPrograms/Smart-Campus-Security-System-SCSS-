import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../utils/constants.dart';

/// Uploads photo/video evidence to Cloudinary using an **unsigned** upload
/// preset. Unsigned uploads only need the cloud name and preset name (no API
/// secret on the device), which is the recommended pattern for client apps.
///
/// Configure [AppConfig.cloudinaryCloudName] and
/// [AppConfig.cloudinaryUploadPreset] to enable uploads. If not configured,
/// [upload] returns null and the report is simply saved without that media.
class CloudinaryService {
  CloudinaryService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  bool get isConfigured =>
      AppConfig.cloudinaryCloudName.isNotEmpty &&
      AppConfig.cloudinaryUploadPreset.isNotEmpty &&
      !AppConfig.cloudinaryCloudName.startsWith('YOUR_') &&
      !AppConfig.cloudinaryUploadPreset.startsWith('YOUR_');

  /// Uploads a single file and returns its secure HTTPS URL, or null on
  /// failure / when unconfigured.
  Future<String?> upload(
    File file, {
    bool isVideo = false,
    String folder = 'scss_reports',
  }) async {
    if (!isConfigured) return null;

    final String resourceType = isVideo ? 'video' : 'image';
    final Uri uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/$resourceType/upload',
    );

    try {
      final http.MultipartRequest request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = AppConfig.cloudinaryUploadPreset
        ..fields['folder'] = folder
        ..files.add(await http.MultipartFile.fromPath('file', file.path));

      final http.StreamedResponse streamed =
          await _client.send(request).timeout(const Duration(seconds: 90));
      final http.Response res = await http.Response.fromStream(streamed);

      if (res.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(res.body) as Map<String, dynamic>;
        return data['secure_url'] as String?;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Uploads several files, returning the URLs that succeeded.
  Future<List<String>> uploadAll(
    List<File> files, {
    bool isVideo = false,
  }) async {
    final List<String> urls = <String>[];
    for (final File file in files) {
      final String? url = await upload(file, isVideo: isVideo);
      if (url != null) urls.add(url);
    }
    return urls;
  }
}
