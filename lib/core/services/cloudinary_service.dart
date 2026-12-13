import 'dart:convert';
import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.localCachedPath,
  });

  final String secureUrl;
  final String localCachedPath;
}

class CloudinaryService {
  CloudinaryService({
    required this.cloudName,
    required this.uploadPreset,
  });

  final String cloudName;
  final String uploadPreset;

  static const int maxBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'webp', 'pdf'];

  bool get isConfigured =>
      cloudName.isNotEmpty &&
      !cloudName.contains('your-cloudinary') &&
      uploadPreset.isNotEmpty;

  /// Compresses images locally, caches them offline, and performs an unsigned
  /// multipart upload to `kaksha_uploads/` without any API secret in client.
  Future<CloudinaryUploadResult> uploadAttachment(File sourceFile) async {
    if (!isConfigured) {
      throw StateError(
        'Cloudinary is not configured. Set CLOUDINARY_CLOUD_NAME and CLOUDINARY_UPLOAD_PRESET.',
      );
    }

    final ext = p.extension(sourceFile.path).replaceFirst('.', '').toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      throw ArgumentError('Unsupported file type: .$ext');
    }

    final cacheDir = await _mediaCacheDir();
    File uploadTarget = sourceFile;

    if (ext != 'pdf') {
      final compressedPath = p.join(
        cacheDir.path,
        '${DateTime.now().millisecondsSinceEpoch}.webp',
      );
      final compressed = await FlutterImageCompress.compressAndGetFile(
        sourceFile.absolute.path,
        compressedPath,
        quality: 80,
        format: CompressFormat.webp,
      );
      if (compressed != null) {
        uploadTarget = File(compressed.path);
      }
    } else {
      final cachedPdf = p.join(
        cacheDir.path,
        '${DateTime.now().millisecondsSinceEpoch}_${p.basename(sourceFile.path)}',
      );
      uploadTarget = await sourceFile.copy(cachedPdf);
    }

    final size = await uploadTarget.length();
    if (size > maxBytes) {
      throw ArgumentError('File exceeds 5 MB limit (${(size / (1024 * 1024)).toStringAsFixed(1)} MB).');
    }

    final resourceType = ext == 'pdf' ? 'raw' : 'image';
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = 'kaksha_uploads'
      ..files.add(await http.MultipartFile.fromPath('file', uploadTarget.path));

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw HttpException('Cloudinary upload failed (${streamed.statusCode}): $body');
    }

    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final secureUrl = decoded['secure_url'] as String;
    return CloudinaryUploadResult(
      secureUrl: secureUrl,
      localCachedPath: uploadTarget.path,
    );
  }

  /// Applies f_auto,q_auto delivery optimization for image URLs only.
  static String optimizedImageUrl(String url) {
    if (!url.contains('/image/upload/')) return url;
    return url.replaceFirst('/image/upload/', '/image/upload/f_auto,q_auto/');
  }

  Future<Directory> _mediaCacheDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'media_cache'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
