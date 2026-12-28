// Photo Service - takes evidence photos and encodes them for upload to Google Drive.

import 'dart:convert';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import '../config/app_config.dart';

class EncodedPhoto {
  final String name;
  final String mimeType;
  final Uint8List bytes;

  EncodedPhoto({required this.name, required this.mimeType, required this.bytes});

  int get sizeKb => (bytes.lengthInBytes / 1024).round();

  Map<String, dynamic> toJson() => {
        'name': name,
        'mimeType': mimeType,
        'base64': base64Encode(bytes),
      };
}

class PhotoService {
  final ImagePicker _picker = ImagePicker();

  /// Opens the camera (or a file picker on web/desktop). Returns null if cancelled.
  Future<EncodedPhoto?> take({bool fromGallery = false}) async {
    final file = await _picker.pickImage(
      source: fromGallery ? ImageSource.gallery : ImageSource.camera,
      maxWidth: AppConfig.photoMaxWidth,
      maxHeight: AppConfig.photoMaxWidth,
      imageQuality: AppConfig.photoQuality,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final name = file.name.isNotEmpty ? file.name : 'gambar_${DateTime.now().millisecondsSinceEpoch}.jpg';
    return EncodedPhoto(name: name, mimeType: file.mimeType ?? _mimeFromName(name), bytes: bytes);
  }

  static String _mimeFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
