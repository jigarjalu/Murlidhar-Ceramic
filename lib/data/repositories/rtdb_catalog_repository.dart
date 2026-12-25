import 'package:firebase_database/firebase_database.dart';
import '../../core/firebase/firebase_service.dart';
import '../../core/utils/admin_validators.dart';
import '../mock_catalog.dart';
import '../models/activity_model.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import 'catalog_repository.dart';

/// Firebase Realtime Database implementation of [CatalogRepository].
class RtdbCatalogRepository implements CatalogRepository {
  final FirebaseService _service;

  RtdbCatalogRepository({FirebaseService? service})
      : _service = service ?? FirebaseService();

  @override
  Stream<List<ProductModel>> watchProducts({String? categoryId}) {
    final Query query = (categoryId != null && categoryId.isNotEmpty)
        ? _service.refs.products.orderByChild('categoryId').equalTo(categoryId)
        : _service.refs.products.orderByChild('nameEnglish');

    return _service.watchValue(query).map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <ProductModel>[];

      final list = <ProductModel>[];
      value.forEach((key, raw) {
        if (raw is Map) {
          list.add(
            ProductModel.fromMap(
              FirebaseService.normalizeMap(raw),
              key.toString(),
            ),
          );
        }
      });
      list.sort((a, b) => a.nameEnglish.compareTo(b.nameEnglish));
      return list;
    });
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final snap = await _service.get(_service.refs.categories);
    final value = snap.value;
    if (value is! Map || value.isEmpty) {
      return List.unmodifiable(MockCatalog.categories);
    }
    final list = <CategoryModel>[];
    value.forEach((key, raw) {
      if (raw is Map) {
        list.add(
          CategoryModel.fromMap(
            FirebaseService.normalizeMap(raw),
            key.toString(),
          ),
        );
      }
    });
    return list;
  }

  @override
  Future<List<ProductModel>> getProducts({String? categoryId}) async {
    final Query query = (categoryId != null && categoryId.isNotEmpty)
        ? _service.refs.products.orderByChild('categoryId').equalTo(categoryId)
        : _service.refs.products;
    final snap = await _service.get(query);
    final value = snap.value;
    if (value is! Map) return [];
    final list = <ProductModel>[];
    value.forEach((key, raw) {
      if (raw is Map) {
        list.add(
          ProductModel.fromMap(
            FirebaseService.normalizeMap(raw),
            key.toString(),
          ),
        );
      }
    });
    return list;
  }

  @override
  Future<List<ProductModel>> getPopularProducts() async {
    final snap = await _service.get(
      _service.refs.products.orderByChild('isPopular').equalTo(true),
    );
    final value = snap.value;
    if (value is! Map) return [];
    final list = <ProductModel>[];
    value.forEach((key, raw) {
      if (raw is Map) {
        list.add(
          ProductModel.fromMap(
            FirebaseService.normalizeMap(raw),
            key.toString(),
          ),
        );
      }
    });
    return list;
  }

  @override
  Future<List<ProductModel>> getFeaturedProducts() async {
    final snap = await _service.get(
      _service.refs.products.orderByChild('isFeatured').equalTo(true),
    );
    final value = snap.value;
    if (value is! Map) return [];
    final list = <ProductModel>[];
    value.forEach((key, raw) {
      if (raw is Map) {
        list.add(
          ProductModel.fromMap(
            FirebaseService.normalizeMap(raw),
            key.toString(),
          ),
        );
      }
    });
    return list;
  }

  @override
  Future<ProductModel?> getProductById(String id) async {
    final snap = await _service.get(_service.refs.product(id));
    final value = snap.value;
    if (value is! Map) return null;
    return ProductModel.fromMap(FirebaseService.normalizeMap(value), id);
  }

  @override
  Future<List<ProductModel>> searchProducts(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final all = await getProducts();
    return all.where((p) {
      return p.nameEnglish.toLowerCase().contains(q) ||
          p.nameGujarati.toLowerCase().contains(q) ||
          p.sizes.any((s) => s.toLowerCase().contains(q)) ||
          p.finishes.any((f) => f.toLowerCase().contains(q)) ||
          p.colors.any((c) => c.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Future<void> addProduct(ProductModel product) async {
    final adminUid = await _service.requireAdmin();
    _validateProduct(product);

    final data = product.toMap()
      ..['createdAt'] = FirebaseService.serverTimestamp
      ..['updatedAt'] = FirebaseService.serverTimestamp;

    await _service.set(_service.refs.product(product.id), data);
    await _logProductActivity(
      type: ActivityType.productAdded,
      title: 'Product Added',
      description: product.nameEnglish,
      actorId: adminUid,
      targetId: product.id,
    );
  }

  @override
  Future<void> updateProduct(ProductModel product) async {
    final adminUid = await _service.requireAdmin();
    _validateProduct(product);

    final data = Map<String, Object?>.from(product.toMap())
      ..['updatedAt'] = FirebaseService.serverTimestamp;

    await _service.update(_service.refs.product(product.id), data);
    await _logProductActivity(
      type: ActivityType.productUpdated,
      title: 'Product Updated',
      description: product.nameEnglish,
      actorId: adminUid,
      targetId: product.id,
    );
  }

  @override
  Future<void> deleteProduct(String id) async {
    final adminUid = await _service.requireAdmin();
    await _service.remove(_service.refs.product(id));
    await _logProductActivity(
      type: ActivityType.productDeleted,
      title: 'Product Deleted',
      description: 'Removed product $id',
      actorId: adminUid,
      targetId: id,
    );
  }

  @override
  Future<void> addCategory(CategoryModel category) async {
    await _service.requireAdmin();
    await _service.set(_service.refs.category(category.id), category.toMap());
  }

  @override
  Future<void> updateCategory(CategoryModel category) async {
    await _service.requireAdmin();
    await _service.update(_service.refs.category(category.id), category.toMap());
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _service.requireAdmin();
    await _service.remove(_service.refs.category(id));
  }

  Future<void> _logProductActivity({
    required ActivityType type,
    required String title,
    required String description,
    required String actorId,
    required String targetId,
  }) async {
    await _service.push(
      _service.refs.activities,
      ActivityModel(
        id: '',
        type: type,
        title: title,
        description: description,
        actorId: actorId,
        targetId: targetId,
        createdAt: DateTime.now(),
      ).toMap(useServerTimestamp: true),
    );
  }

  void _validateProduct(ProductModel product) {
    final guErr = AdminProductValidator.validateName(
      product.nameGujarati,
      fieldLabel: 'Gujarati Name',
    );
    if (guErr != null) throw ArgumentError(guErr);

    final enErr = AdminProductValidator.validateName(
      product.nameEnglish,
      fieldLabel: 'English Name',
    );
    if (enErr != null) throw ArgumentError(enErr);

    if (product.images.isEmpty) {
      throw ArgumentError('At least one product image URL is required.');
    }
    for (final img in product.images) {
      final urlErr = AdminProductValidator.validateHttpsImageUrl(img);
      if (urlErr != null) throw ArgumentError(urlErr);
    }

    if (product.pricePerSqFt != null && product.pricePerSqFt! < 0) {
      throw ArgumentError('Price per sq ft cannot be negative.');
    }
  }
}
