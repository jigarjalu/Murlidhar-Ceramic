import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../utils/admin_validators.dart';

/// Exception thrown when an image fails validation or Cloudinary upload fails.
class CloudinaryUploadException implements Exception {
  final String message;
  const CloudinaryUploadException(this.message);

  @override
  String toString() => message;
}

/// Uploads validated product images to Cloudinary using an unsigned preset.
///
/// Never stores or uses a Cloudinary API secret in the Flutter client.
class CloudinaryService {
  static const String defaultCloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
    defaultValue: 'd3hsdh1k',
  );
  static const String defaultUploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
    defaultValue: 'murlidhar_ceramic',
  );
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final String cloudName;
  final String uploadPreset;
  final http.Client? _httpClient;

  const CloudinaryService({
    this.cloudName = defaultCloudName,
    this.uploadPreset = defaultUploadPreset,
    http.Client? httpClient,
  }) : _httpClient = httpClient;

  Uri get uploadEndpoint => Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );

  /// Validates file extension and byte size before uploading.
  static String? validateImageFile({
    required String fileName,
    required int byteLength,
  }) {
    final dotIndex = fileName.lastIndexOf('.');
    final ext = dotIndex == -1
        ? ''
        : fileName.substring(dotIndex + 1).toLowerCase().trim();
    if (!allowedExtensions.contains(ext)) {
      return 'Only JPG, JPEG, PNG, and WEBP images are allowed.';
    }
    if (byteLength <= 0) {
      return 'Selected image file is empty.';
    }
    if (byteLength > maxFileSizeBytes) {
      return 'Image size must be 5 MB or smaller.';
    }
    return null;
  }

  /// Picks an image from gallery and uploads it to Cloudinary.
  /// Returns `null` if the user cancels picking.
  Future<String?> pickAndUploadImage({
    ImageSource source = ImageSource.gallery,
    String folder = 'murlidhar_ceramic/products',
  }) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 88,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    return uploadBytes(
      bytes: bytes,
      fileName: picked.name.isEmpty ? 'tile_image.jpg' : picked.name,
      folder: folder,
    );
  }

  /// Uploads raw image bytes to Cloudinary and returns the verified `https://` URL.
  Future<String> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    String folder = 'murlidhar_ceramic/products',
  }) async {
    final validationError = validateImageFile(
      fileName: fileName,
      byteLength: bytes.length,
    );
    if (validationError != null) {
      throw CloudinaryUploadException(validationError);
    }

    final client = _httpClient ?? http.Client();
    final shouldCloseClient = _httpClient == null;

    try {
      final request = http.MultipartRequest('POST', uploadEndpoint)
        ..fields['upload_preset'] = uploadPreset
        ..fields['folder'] = folder
        ..files.add(
          http.MultipartFile.fromBytes('file', bytes, filename: fileName),
        );

      final streamed = await client.send(request);
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw const CloudinaryUploadException(
          'Image upload failed. Please check your Cloudinary preset and network.',
        );
      }

      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) {
        throw const CloudinaryUploadException('Unexpected upload response.');
      }

      final secureUrl = (body['secure_url'] as String? ?? '').trim();
      final urlErr = AdminProductValidator.validateHttpsImageUrl(secureUrl);
      if (urlErr != null || !secureUrl.startsWith('https://res.cloudinary.com/')) {
        throw const CloudinaryUploadException(
          'Uploaded image did not return a valid Cloudinary HTTPS URL.',
        );
      }

      return secureUrl;
    } finally {
      if (shouldCloseClient) {
        client.close();
      }
    }
  }

  /// Injects Cloudinary auto-format and auto-quality transforms for fast loading.
  static String optimizedShowcaseUrl(String url, {int width = 800}) {
    const marker = '/image/upload/';
    if (!url.startsWith('https://res.cloudinary.com/') ||
        !url.contains(marker)) {
      return url;
    }
    if (url.contains('/image/upload/f_auto')) {
      return url;
    }
    return url.replaceFirst(marker, '/image/upload/f_auto,q_auto,w_$width/');
  }
}
