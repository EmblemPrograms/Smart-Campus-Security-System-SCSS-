import 'dart:io';

import 'package:image_picker/image_picker.dart';

/// Wrapper around `image_picker` for capturing/selecting photo and video
/// evidence.
class MediaService {
  final ImagePicker _picker = ImagePicker();

  Future<File?> pickImage({bool fromCamera = false}) async {
    final XFile? file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1920,
    );
    return file == null ? null : File(file.path);
  }

  Future<List<File>> pickImages() async {
    final List<XFile> files = await _picker.pickMultiImage(imageQuality: 70);
    return files.map((XFile f) => File(f.path)).toList();
  }

  Future<File?> pickVideo({bool fromCamera = false}) async {
    final XFile? file = await _picker.pickVideo(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxDuration: const Duration(minutes: 2),
    );
    return file == null ? null : File(file.path);
  }
}
