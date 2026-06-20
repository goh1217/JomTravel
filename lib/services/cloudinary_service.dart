import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Uploads listing photos to Cloudinary using an **unsigned** upload preset.
///
/// This avoids needing Firebase Storage (and a Blaze plan). The cloud name and
/// preset are read from `.env`:
///   CLOUDINARY_CLOUD_NAME
///   CLOUDINARY_UPLOAD_PRESET
///
/// Returns the hosted `secure_url` on success, or null on failure / when the
/// keys are not configured (so the listing flow can degrade gracefully).
class CloudinaryService {
  static final String _cloudName = dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
  static final String _uploadPreset =
      dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';

  /// True when both the cloud name and preset are present in `.env`.
  static bool get isConfigured =>
      _cloudName.isNotEmpty && _uploadPreset.isNotEmpty;

  /// Uploads a single picked image and returns its `secure_url`.
  ///
  /// Uses `fromBytes` so the same code path works on web and mobile.
  Future<String?> uploadImage(XFile file) async {
    if (!isConfigured) {
      debugPrint(
        '[CloudinaryService] Not configured. Set CLOUDINARY_CLOUD_NAME and '
        'CLOUDINARY_UPLOAD_PRESET in .env',
      );
      return null;
    }

    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
      );
      final bytes = await file.readAsBytes();

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..files.add(
          http.MultipartFile.fromBytes('file', bytes, filename: file.name),
        );

      // Guard against a hung upload leaving the UI spinning forever.
      final streamed = await request.send().timeout(
            const Duration(seconds: 45),
          );
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['secure_url'] as String?;
      }

      debugPrint(
        '[CloudinaryService] upload HTTP ${response.statusCode}: ${response.body}',
      );
    } catch (e) {
      debugPrint('[CloudinaryService] upload Exception: $e');
    }
    return null;
  }
}
