import 'package:flutter_test/flutter_test.dart';
import 'package:murlidhar_ceramic/core/utils/admin_validators.dart';

void main() {
  group('AdminProductValidator', () {
    test('validates non-empty product names within 120 chars', () {
      expect(
        AdminProductValidator.validateName('', fieldLabel: 'English Name'),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateName(
          'A' * 121,
          fieldLabel: 'English Name',
        ),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateName(
          'Royal Statuario Glazed',
          fieldLabel: 'English Name',
        ),
        isNull,
      );
    });

    test('requires valid https:// image URLs', () {
      expect(AdminProductValidator.validateHttpsImageUrl(''), isNotNull);
      expect(
        AdminProductValidator.validateHttpsImageUrl(
          'http://example.com/tile.jpg',
        ),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateHttpsImageUrl('javascript:alert(1)'),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateHttpsImageUrl(
          'https://images.unsplash.com/photo-1600585154340-be6161a56a0c',
        ),
        isNull,
      );
    });

    test('validates price only when showPrice is enabled', () {
      expect(
        AdminProductValidator.validateOptionalPrice('', showPrice: false),
        isNull,
      );
      expect(
        AdminProductValidator.validateOptionalPrice('', showPrice: true),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateOptionalPrice('-10', showPrice: true),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateOptionalPrice('abc', showPrice: true),
        isNotNull,
      );
      expect(
        AdminProductValidator.validateOptionalPrice('125', showPrice: true),
        isNull,
      );
    });
  });
}
