import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/utils/admin_validators.dart';
import '../mock_catalog.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import 'catalog_repository.dart';

/// Live Firestore catalog repository.
///
/// Public reads are allowed for catalog browsing; all write/delete operations
/// verify administrator Custom Claims and validate inputs before persistence.
class FirebaseCatalogRepository implements CatalogRepository {
  static const String _categoriesCollection = 'categories';
  static const String _productsCollection = 'products';

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseCatalogRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<ProductModel>> watchProducts({String? categoryId}) {
    Query<Map<String, dynamic>> query = _firestore.collection(_productsCollection);
    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.where('categoryId', isEqualTo: categoryId);
    }
    return query.snapshots().map(
          (snap) => snap.docs
              .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final snapshot = await _firestore.collection(_categoriesCollection).get();
    if (snapshot.docs.isEmpty) {
      return List.unmodifiable(MockCatalog.categories);
    }
    return snapshot.docs
        .map((doc) => CategoryModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<List<ProductModel>> getProducts({String? categoryId}) async {
    Query<Map<String, dynamic>> query = _firestore.collection(_productsCollection);
    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.where('categoryId', isEqualTo: categoryId);
    }
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<List<ProductModel>> getPopularProducts() async {
    final snapshot = await _firestore
        .collection(_productsCollection)
        .where('isPopular', isEqualTo: true)
        .get();
    return snapshot.docs
        .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<List<ProductModel>> getFeaturedProducts() async {
    final snapshot = await _firestore
        .collection(_productsCollection)
        .where('isFeatured', isEqualTo: true)
        .get();
    return snapshot.docs
        .map((doc) => ProductModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  @override
  Future<ProductModel?> getProductById(String id) async {
    final doc = await _firestore.collection(_productsCollection).doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return ProductModel.fromMap(doc.data()!, doc.id);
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
    await _requireAdmin();
    _validateProduct(product);
    await _firestore
        .collection(_productsCollection)
        .doc(product.id)
        .set(product.toMap());
  }

  @override
  Future<void> updateProduct(ProductModel product) async {
    await _requireAdmin();
    _validateProduct(product);
    await _firestore
        .collection(_productsCollection)
        .doc(product.id)
        .set(product.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteProduct(String id) async {
    await _requireAdmin();
    await _firestore.collection(_productsCollection).doc(id).delete();
  }

  @override
  Future<void> addCategory(CategoryModel category) async {
    await _requireAdmin();
    _validateCategory(category);
    await _firestore
        .collection(_categoriesCollection)
        .doc(category.id)
        .set(category.toMap());
  }

  @override
  Future<void> updateCategory(CategoryModel category) async {
    await _requireAdmin();
    _validateCategory(category);
    await _firestore
        .collection(_categoriesCollection)
        .doc(category.id)
        .set(category.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _requireAdmin();
    await _firestore.collection(_categoriesCollection).doc(id).delete();
  }

  void _validateCategory(CategoryModel category) {
    final guErr = AdminCategoryValidator.validateName(
      category.nameGujarati,
      fieldLabel: 'Gujarati Name',
    );
    if (guErr != null) throw ArgumentError(guErr);

    final enErr = AdminCategoryValidator.validateName(
      category.nameEnglish,
      fieldLabel: 'English Name',
    );
    if (enErr != null) throw ArgumentError(enErr);

    final imgErr = AdminCategoryValidator.validateImageUrl(category.imageUrl);
    if (imgErr != null) throw ArgumentError(imgErr);

    if (category.itemCount < 0) {
      throw ArgumentError('Item count cannot be negative.');
    }
  }

  Future<void> _requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication required.');
    }
    final tokenResult = await user.getIdTokenResult();
    if (tokenResult.claims?['admin'] != true) {
      throw StateError('Administrator privileges required.');
    }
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
