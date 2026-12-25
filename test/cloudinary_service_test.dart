import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:murlidhar_ceramic/core/services/cloudinary_service.dart';

void main() {
  group('CloudinaryService', () {
    test('validates allowed image extensions and max 5 MB size', () {
      expect(
        CloudinaryService.validateImageFile(
          fileName: 'tile.jpg',
          byteLength: 1024,
        ),
        isNull,
      );
      expect(
        CloudinaryService.validateImageFile(
          fileName: 'tile.webp',
          byteLength: 2048,
        ),
        isNull,
      );
      expect(
        CloudinaryService.validateImageFile(
          fileName: 'malware.exe',
          byteLength: 1024,
        ),
        isNotNull,
      );
      expect(
        CloudinaryService.validateImageFile(
          fileName: 'huge.png',
          byteLength: CloudinaryService.maxFileSizeBytes + 1,
        ),
        isNotNull,
      );
      expect(
        CloudinaryService.validateImageFile(
          fileName: 'empty.jpg',
          byteLength: 0,
        ),
        isNotNull,
      );
    });

    test('uploads bytes and returns verified Cloudinary HTTPS URL', () async {
      final mockClient = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.cloudinary.com/v1_1/d3hsdh1k/image/upload',
        );
        return http.Response(
          jsonEncode({
            'secure_url':
                'https://res.cloudinary.com/d3hsdh1k/image/upload/v123/murlidhar_ceramic/products/tile.jpg',
          }),
          200,
        );
      });

      final service = CloudinaryService(httpClient: mockClient);
      final url = await service.uploadBytes(
        bytes: Uint8List.fromList([1, 2, 3, 4]),
        fileName: 'tile.jpg',
      );

      expect(url, startsWith('https://res.cloudinary.com/d3hsdh1k/'));
    });

    test('rejects non-Cloudinary or non-HTTPS upload response URLs', () async {
      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode({'secure_url': 'http://evil.example.com/tile.jpg'}),
          200,
        );
      });

      final service = CloudinaryService(httpClient: mockClient);
      await expectLater(
        () => service.uploadBytes(
          bytes: Uint8List.fromList([1, 2, 3, 4]),
          fileName: 'tile.jpg',
        ),
        throwsA(isA<CloudinaryUploadException>()),
      );
    });

    test('optimizedShowcaseUrl injects f_auto,q_auto,w_800 for Cloudinary URLs',
        () {
      const raw =
          'https://res.cloudinary.com/d3hsdh1k/image/upload/v123/tile.jpg';
      expect(
        CloudinaryService.optimizedShowcaseUrl(raw),
        'https://res.cloudinary.com/d3hsdh1k/image/upload/f_auto,q_auto,w_800/v123/tile.jpg',
      );
      const nonCloudinary = 'https://images.unsplash.com/photo-1';
      expect(
        CloudinaryService.optimizedShowcaseUrl(nonCloudinary),
        nonCloudinary,
      );
    });
  });
}
