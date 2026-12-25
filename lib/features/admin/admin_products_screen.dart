import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_config.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/admin_validators.dart';
import '../../data/models/product_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/product_image.dart';
import '../../widgets/skeleton_loader.dart';
import '../common/providers/app_providers.dart';
import 'providers/admin_providers.dart';

enum ProductSortOrder { nameAsc, priceLowHigh, priceHighLow }

class AdminProductsScreen extends ConsumerStatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  ConsumerState<AdminProductsScreen> createState() =>
      _AdminProductsScreenState();
}

class _AdminProductsScreenState extends ConsumerState<AdminProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';
  String _selectedCategory = 'all';
  ProductSortOrder _sortOrder = ProductSortOrder.nameAsc;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() => _searchQuery = value.trim().toLowerCase());
      }
    });
  }

  void _showProductFormDialog(
    BuildContext context, {
    ProductModel? existing,
  }) {
    final guNameController =
        TextEditingController(text: existing?.nameGujarati ?? '');
    final enNameController =
        TextEditingController(text: existing?.nameEnglish ?? '');
    final categoryController =
        TextEditingController(text: existing?.categoryId ?? 'cat_vitrified');
    final sizeController = TextEditingController(
      text: existing?.sizes.join(', ') ?? '',
    );
    final finishController = TextEditingController(
      text: existing?.finishes.join(', ') ?? '',
    );
    final colorController = TextEditingController(
      text: existing?.colors.join(', ') ?? '',
    );
    final imageController = TextEditingController(
      text: existing?.images.firstOrNull ?? '',
    );
    final guDescController = TextEditingController(
      text: existing?.descriptionGujarati ?? '',
    );
    final enDescController = TextEditingController(
      text: existing?.descriptionEnglish ?? '',
    );
    bool showPrice = existing?.showPrice ?? false;
    bool isPopular = existing?.isPopular ?? false;
    bool isFeatured = existing?.isFeatured ?? false;
    bool isUploadingImage = false;
    final priceController = TextEditingController(
      text: existing?.pricePerSqFt != null
          ? existing!.pricePerSqFt!.toStringAsFixed(0)
          : '',
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.creamCard,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            existing == null ? '+ Add Product' : 'Edit Product',
            style: AppTypography.heading(fontSize: 18),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: guNameController,
                  decoration: const InputDecoration(
                    labelText: 'ગુજરાતી નામ (Gujarati Name)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: enNameController,
                  decoration: const InputDecoration(labelText: 'English Name'),
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (_) {
                    final dynamicCats =
                        ref.read(categoriesProvider).valueOrNull;
                    final categoryChoices = (dynamicCats != null &&
                            dynamicCats.isNotEmpty)
                        ? dynamicCats
                            .map((c) => {
                                  'id': c.id,
                                  'gu': c.nameGujarati,
                                  'en': c.nameEnglish,
                                })
                            .toList()
                        : AppConfig.categories;
                    final selectedVal = categoryChoices
                            .any((c) => c['id'] == categoryController.text)
                        ? categoryController.text
                        : categoryChoices.first['id'];

                    return DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedVal,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: categoryChoices.map((c) {
                        return DropdownMenuItem<String>(
                          value: c['id'],
                          child: Text(
                            '${c['gu']} (${c['en']})',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => categoryController.text = val);
                        }
                      },
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: sizeController,
                  decoration: const InputDecoration(
                    labelText: 'Sizes (optional, comma separated)',
                    hintText: 'e.g. 600x600, 800x800',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: finishController,
                  decoration: const InputDecoration(
                    labelText: 'Finishes (optional, comma separated)',
                    hintText: 'e.g. Glossy, Matt',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: colorController,
                  decoration: const InputDecoration(
                    labelText: 'Colors (optional, comma separated)',
                    hintText: 'e.g. White, Grey',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: imageController,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Image URL (or upload below)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ProductImage(
                          imageUrl: imageController.text.trim(),
                          width: 48,
                          height: 48,
                          borderRadius: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: isUploadingImage
                        ? null
                        : () async {
                            setDialogState(() => isUploadingImage = true);
                            try {
                              final uploadedUrl = await const CloudinaryService()
                                  .pickAndUploadImage();
                              if (uploadedUrl != null) {
                                setDialogState(() {
                                  imageController.text = uploadedUrl;
                                });
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Image uploaded to Cloudinary!',
                                      ),
                                    ),
                                  );
                                }
                              }
                            } on CloudinaryUploadException catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.message)),
                                );
                              }
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not upload image. Try again.',
                                    ),
                                  ),
                                );
                              }
                            } finally {
                              if (ctx.mounted) {
                                setDialogState(() => isUploadingImage = false);
                              }
                            }
                          },
                    icon: isUploadingImage
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: Text(
                      isUploadingImage
                          ? 'Uploading to Cloudinary...'
                          : 'Upload Tile Image (Cloudinary)',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: guDescController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Gujarati Description',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: enDescController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'English Description',
                  ),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Popular Product'),
                  value: isPopular,
                  activeColor: AppColors.goldStart,
                  onChanged: (v) => setDialogState(() => isPopular = v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Featured Product'),
                  value: isFeatured,
                  activeColor: AppColors.goldStart,
                  onChanged: (v) =>
                      setDialogState(() => isFeatured = v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Price to Customers'),
                  subtitle: const Text(
                    'When disabled, customers see "Inquiry for best price"',
                    style: TextStyle(fontSize: 11),
                  ),
                  value: showPrice,
                  activeColor: AppColors.goldStart,
                  onChanged: (v) => setDialogState(() => showPrice = v ?? false),
                ),
                if (showPrice)
                  TextField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Price per Sq Ft (₹)',
                      prefixText: '₹ ',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.goldStart,
                foregroundColor: AppColors.goldButtonText,
              ),
              onPressed: () async {
                final guErr = AdminProductValidator.validateName(
                  guNameController.text,
                  fieldLabel: 'Gujarati Name',
                );
                final enErr = AdminProductValidator.validateName(
                  enNameController.text,
                  fieldLabel: 'English Name',
                );
                final imgErr = AdminProductValidator.validateHttpsImageUrl(
                  imageController.text,
                );
                final priceErr = AdminProductValidator.validateOptionalPrice(
                  priceController.text,
                  showPrice: showPrice,
                );
                final firstError = guErr ?? enErr ?? imgErr ?? priceErr;
                if (firstError != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(firstError)),
                  );
                  return;
                }

                final product = ProductModel(
                  id: existing?.id ??
                      'prod_custom_${DateTime.now().millisecondsSinceEpoch}',
                  categoryId: categoryController.text.trim(),
                  nameGujarati: guNameController.text.trim(),
                  nameEnglish: enNameController.text.trim(),
                  sizes: sizeController.text
                      .split(',')
                      .map((s) => s.trim())
                      .where((s) => s.isNotEmpty)
                      .toList(),
                  finishes: finishController.text
                      .split(',')
                      .map((f) => f.trim())
                      .where((f) => f.isNotEmpty)
                      .toList(),
                  colors: colorController.text
                      .split(',')
                      .map((c) => c.trim())
                      .where((c) => c.isNotEmpty)
                      .toList(),
                  images: [imageController.text.trim()],
                  descriptionGujarati: guDescController.text.trim(),
                  descriptionEnglish: enDescController.text.trim(),
                  showPrice: showPrice,
                  pricePerSqFt: showPrice
                      ? double.tryParse(priceController.text.trim())
                      : null,
                  isPopular: isPopular,
                  isFeatured: isFeatured,
                );

                try {
                  final repo = ref.read(adminCatalogRepositoryProvider);
                  if (existing == null) {
                    await repo.addProduct(product);
                  } else {
                    await repo.updateProduct(product);
                  }
                  ref.invalidate(allProductsProvider);
                  ref.invalidate(popularProductsProvider);
                  ref.invalidate(adminDashboardStatsProvider);

                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          existing == null
                              ? 'Product added successfully!'
                              : 'Product updated successfully!',
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Unable to save product: $e',
                        ),
                      ),
                    );
                  }
                }
              },
              child: const Text('Save Product'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ProductModel product) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.creamCard,
        title: const Text('Delete Product'),
        content: Text(
          'Are you sure you want to delete "${product.nameEnglish}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.errorRed),
            onPressed: () async {
              try {
                await ref
                    .read(adminCatalogRepositoryProvider)
                    .deleteProduct(product.id);
                ref.invalidate(allProductsProvider);
                ref.invalidate(popularProductsProvider);
                ref.invalidate(adminDashboardStatsProvider);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product deleted.')),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to delete product: $e')),
                  );
                }
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  List<ProductModel> _applyFiltersAndSort(List<ProductModel> products) {
    final filtered = products.where((p) {
      if (_selectedCategory != 'all' && p.categoryId != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      return p.nameEnglish.toLowerCase().contains(_searchQuery) ||
          p.nameGujarati.toLowerCase().contains(_searchQuery) ||
          p.sizes.any((s) => s.toLowerCase().contains(_searchQuery)) ||
          p.colors.any((c) => c.toLowerCase().contains(_searchQuery));
    }).toList();

    switch (_sortOrder) {
      case ProductSortOrder.nameAsc:
        filtered.sort((a, b) => a.nameEnglish.compareTo(b.nameEnglish));
      case ProductSortOrder.priceLowHigh:
        filtered.sort(
          (a, b) => (a.pricePerSqFt ?? 0).compareTo(b.pricePerSqFt ?? 0),
        );
      case ProductSortOrder.priceHighLow:
        filtered.sort(
          (a, b) => (b.pricePerSqFt ?? 0).compareTo(a.pricePerSqFt ?? 0),
        );
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(adminProductsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        title: const Text('Manage Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Products',
            onPressed: () => ref.invalidate(adminProductsStreamProvider),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: '+ Add Product',
            onPressed: () => _showProductFormDialog(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.goldStart,
        foregroundColor: AppColors.goldButtonText,
        icon: const Icon(Icons.add),
        label: const Text('+ Add Product'),
        onPressed: () => _showProductFormDialog(context),
      ),
      body: Column(
        children: [
          // Search, Category Filter & Sort Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search tiles by name, size, or color...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.creamCard,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppColors.creamCardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.creamCard,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.creamCardBorder,
                            ),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'all',
                            child: Text(
                              'All Categories',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          ...AppConfig.categories.map(
                            (c) => DropdownMenuItem<String>(
                              value: c['id'],
                              child: Text(
                                c['en'] ?? '',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedCategory = val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<ProductSortOrder>(
                      value: _sortOrder,
                      underline: const SizedBox.shrink(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.goldDark,
                        fontWeight: FontWeight.w600,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: ProductSortOrder.nameAsc,
                          child: Text('Name A-Z'),
                        ),
                        DropdownMenuItem(
                          value: ProductSortOrder.priceLowHigh,
                          child: Text('Price Low-High'),
                        ),
                        DropdownMenuItem(
                          value: ProductSortOrder.priceHighLow,
                          child: Text('Price High-Low'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _sortOrder = val);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: productsAsync.when(
              data: (allProducts) {
                final products = _applyFiltersAndSort(allProducts);
                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 48,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          allProducts.isEmpty
                              ? 'No products added yet.'
                              : 'No products match your search/filter.',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = products[index];

                    return GlassCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: ProductImage(
                              imageUrl: item.images.isNotEmpty
                                  ? item.images.first
                                  : '',
                              width: 64,
                              height: 64,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.nameEnglish,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.nameGujarati,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.showPrice && item.pricePerSqFt != null
                                      ? '₹ ${item.pricePerSqFt!.toStringAsFixed(0)} / sqft'
                                      : 'Price Hidden (Inquiry)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: item.showPrice
                                        ? AppColors.goldDark
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () => _showProductFormDialog(
                              context,
                              existing: item,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.errorRed,
                              size: 20,
                            ),
                            onPressed: () => _confirmDelete(context, item),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: 5,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, __) => const SkeletonLoader(
                  width: double.infinity,
                  height: 88,
                  borderRadius: 16,
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.errorRed,
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Error loading products: $err',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(adminProductsStreamProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
