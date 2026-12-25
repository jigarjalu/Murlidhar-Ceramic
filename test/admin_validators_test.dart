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

  group('AdminCategoryValidator', () {
    test('validates non-empty category names within 100 chars', () {
      expect(
        AdminCategoryValidator.validateName('', fieldLabel: 'English Name'),
        isNotNull,
      );
      expect(
        AdminCategoryValidator.validateName(
          'A' * 101,
          fieldLabel: 'English Name',
        ),
        isNotNull,
      );
      expect(
        AdminCategoryValidator.validateName(
          'Vitrified Tiles',
          fieldLabel: 'English Name',
        ),
        isNull,
      );
    });

    test('validates category image URL and non-negative itemCount', () {
      expect(AdminCategoryValidator.validateImageUrl(''), isNull);
      expect(
        AdminCategoryValidator.validateImageUrl('assets/images/logo.png'),
        isNull,
      );
      expect(
        AdminCategoryValidator.validateImageUrl(
          'https://res.cloudinary.com/d3hsdh1k/image/upload/v1/cat.jpg',
        ),
        isNull,
      );
      expect(
        AdminCategoryValidator.validateImageUrl('http://insecure.com/cat.jpg'),
        isNotNull,
      );
      expect(AdminCategoryValidator.validateItemCount('12'), isNull);
      expect(AdminCategoryValidator.validateItemCount('-1'), isNotNull);
    });
  });
}
