import '../models/category_model.dart';
import '../models/product_model.dart';

abstract class CatalogRepository {
  Stream<List<ProductModel>> watchProducts({String? categoryId});
  Future<List<CategoryModel>> getCategories();
  Future<List<ProductModel>> getProducts({String? categoryId});
  Future<List<ProductModel>> getPopularProducts();
  Future<List<ProductModel>> getFeaturedProducts();
  Future<ProductModel?> getProductById(String id);
  Future<List<ProductModel>> searchProducts(String query);
  Future<void> addProduct(ProductModel product);
  Future<void> updateProduct(ProductModel product);
  Future<void> deleteProduct(String id);
  Future<void> addCategory(CategoryModel category);
  Future<void> updateCategory(CategoryModel category);
  Future<void> deleteCategory(String id);
}
