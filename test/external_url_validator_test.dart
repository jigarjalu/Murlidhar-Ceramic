import 'package:flutter_test/flutter_test.dart';
import 'package:murlidhar_ceramic/core/utils/external_url_validator.dart';

void main() {
  group('ExternalUrlValidator', () {
    test('allows safe https, whatsapp, and tel URIs', () {
      expect(
        ExternalUrlValidator.isAllowedExternalUri(
          Uri.parse('https://wa.me/919979079013?text=Hello'),
        ),
        isTrue,
      );
      expect(
        ExternalUrlValidator.isAllowedExternalUri(
          Uri.parse('whatsapp://send?phone=919979079013&text=Hello'),
        ),
        isTrue,
      );
      expect(
        ExternalUrlValidator.isAllowedExternalUri(
          Uri.parse('tel:+919979079013'),
        ),
        isTrue,
      );
    });

    test('blocks unsafe or malformed external URIs', () {
      expect(
        ExternalUrlValidator.isAllowedExternalUri(
          Uri.parse('http://example.com/test'),
        ),
        isFalse,
      );
      expect(
        ExternalUrlValidator.isAllowedExternalUri(
          Uri.parse('javascript:alert(1)'),
        ),
        isFalse,
      );
      expect(
        ExternalUrlValidator.isAllowedExternalUri(
          Uri.parse('file:///etc/passwd'),
        ),
        isFalse,
      );
      expect(
        ExternalUrlValidator.isAllowedExternalUri(
          Uri.parse('tel:123'),
        ),
        isFalse,
      );
    });

    test('sanitizes control characters and enforces maxLength', () {
      final sanitized = ExternalUrlValidator.sanitizeMessageText(
        '  Hello\x00World\x07!  ',
        maxLength: 10,
      );
      expect(sanitized, 'HelloWorld');
    });
  });
}
