import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/admin_validators.dart';
import '../../data/models/category_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/product_image.dart';
import '../../widgets/skeleton_loader.dart';
import '../common/providers/app_providers.dart';
import 'providers/admin_providers.dart';

class AdminCategoriesScreen extends ConsumerStatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  ConsumerState<AdminCategoriesScreen> createState() =>
      _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends ConsumerState<AdminCategoriesScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';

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

  void _showCategoryFormDialog(
    BuildContext context, {
    CategoryModel? existing,
  }) {
    final guNameController =
        TextEditingController(text: existing?.nameGujarati ?? '');
    final enNameController =
        TextEditingController(text: existing?.nameEnglish ?? '');
    final iconController =
        TextEditingController(text: existing?.iconName ?? '');
    final imageController = TextEditingController(
      text: existing?.imageUrl ?? '',
    );
    final itemCountController = TextEditingController(
      text: existing != null ? '${existing.itemCount}' : '',
    );
    bool isUploadingImage = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.creamCard,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            existing == null ? '+ Add Category' : 'Edit Category',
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
                TextField(
                  controller: iconController,
                  decoration: const InputDecoration(
                    labelText: 'Icon Key (e.g. glazed, vitrified, bath)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: itemCountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Display Item Count',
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
                              final uploadedUrl =
                                  await const CloudinaryService()
                                      .pickAndUploadImage(
                                folder: 'murlidhar_ceramic/categories',
                              );
                              if (uploadedUrl != null) {
                                setDialogState(() {
                                  imageController.text = uploadedUrl;
                                });
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Category image uploaded to Cloudinary!',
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
                          : 'Upload Category Image (Cloudinary)',
                    ),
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
                final guErr = AdminCategoryValidator.validateName(
                  guNameController.text,
                  fieldLabel: 'Gujarati Name',
                );
                final enErr = AdminCategoryValidator.validateName(
                  enNameController.text,
                  fieldLabel: 'English Name',
                );
                final imgErr = AdminCategoryValidator.validateImageUrl(
                  imageController.text,
                );
                final countErr = AdminCategoryValidator.validateItemCount(
                  itemCountController.text,
                );
                final firstError = guErr ?? enErr ?? imgErr ?? countErr;
                if (firstError != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(firstError)),
                  );
                  return;
                }

                final category = CategoryModel(
                  id: existing?.id ??
                      'cat_custom_${DateTime.now().millisecondsSinceEpoch}',
                  nameGujarati: guNameController.text.trim(),
                  nameEnglish: enNameController.text.trim(),
                  iconName: iconController.text.trim().isEmpty
                      ? 'category'
                      : iconController.text.trim(),
                  imageUrl: imageController.text.trim(),
                  itemCount:
                      int.tryParse(itemCountController.text.trim()) ?? 0,
                );

                try {
                  final repo = ref.read(adminCatalogRepositoryProvider);
                  if (existing == null) {
                    await repo.addCategory(category);
                  } else {
                    await repo.updateCategory(category);
                  }
                  ref.invalidate(categoriesProvider);

                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          existing == null
                              ? 'Category added successfully!'
                              : 'Category updated successfully!',
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Unable to save category: $e'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Save Category'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, CategoryModel category) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.creamCard,
        title: const Text('Delete Category'),
        content: Text(
          'Are you sure you want to delete "${category.nameEnglish}"?',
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
                    .deleteCategory(category.id);
                ref.invalidate(categoriesProvider);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Category deleted.')),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Unable to delete category: $e')),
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

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authStateProvider);
    if (currentUser == null || !currentUser.isAdmin) {
      return const Scaffold(
        body: Center(
          child: Text('Administrator authorization required.'),
        ),
      );
    }

    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        title: const Text('Manage Categories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: '+ Add Category',
            onPressed: () => _showCategoryFormDialog(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.goldStart,
        foregroundColor: AppColors.goldButtonText,
        icon: const Icon(Icons.add),
        label: const Text('+ Add Category'),
        onPressed: () => _showCategoryFormDialog(context),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search categories (English or Gujarati)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.creamCard,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: AppColors.creamCardBorder),
                ),
              ),
            ),
          ),
          Expanded(
            child: categoriesAsync.when(
              data: (categories) {
                final filtered = _searchQuery.isEmpty
                    ? categories
                    : categories
                        .where(
                          (c) =>
                              c.nameEnglish
                                  .toLowerCase()
                                  .contains(_searchQuery) ||
                              c.nameGujarati
                                  .toLowerCase()
                                  .contains(_searchQuery),
                        )
                        .toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No categories found.'));
                }

                return RefreshIndicator(
                  color: AppColors.goldStart,
                  onRefresh: () async => ref.invalidate(categoriesProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final cat = filtered[index];
                      return GlassCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: ProductImage(
                                imageUrl: cat.imageUrl,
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
                                    cat.nameEnglish,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cat.nameGujarati,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${cat.itemCount} items • ID: ${cat.id}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _showCategoryFormDialog(
                                context,
                                existing: cat,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.errorRed,
                                size: 20,
                              ),
                              onPressed: () => _confirmDelete(context, cat),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, __) => const SkeletonLoader(
                  width: double.infinity,
                  height: 88,
                  borderRadius: 16,
                ),
              ),
              error: (err, _) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
    );
  }
}
