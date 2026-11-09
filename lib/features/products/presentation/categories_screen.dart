import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../domain/product.dart';
import 'products_providers.dart';

/// Gestion des categories du catalogue.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.categoriesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoryDialog(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l10n.categoryNew),
      ),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => EmptyState(
          icon: Icons.error_outline,
          title: l10n.errorTitle,
          body: l10n.databaseErrorBody,
        ),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.category_outlined,
              title: l10n.categoriesTitle,
              body: l10n.categoryNew,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final category = list[index];
              return AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  title: Text(
                    category.displayName(
                      arabic:
                          Localizations.localeOf(context).languageCode == 'ar',
                    ),
                  ),
                  subtitle: Text(l10n.categoryCount(category.productCount)),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'rename') {
                        await _showCategoryDialog(
                          context,
                          ref,
                          existing: category,
                        );
                      } else {
                        await ref
                            .read(productsDaoProvider)
                            .archiveCategory(category.id);
                        ref.invalidate(categoriesProvider);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.categoryArchived)),
                          );
                        }
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'rename',
                        child: Text(l10n.commonSave),
                      ),
                      PopupMenuItem(
                        value: 'archive',
                        child: Text(l10n.categoryArchive),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showCategoryDialog(
    BuildContext context,
    WidgetRef ref, {
    Category? existing,
  }) async {
    final l10n = context.l10n;
    final name = TextEditingController(text: existing?.name ?? '');
    final nameAr = TextEditingController(text: existing?.nameAr ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? l10n.categoryNew : l10n.categoriesTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.categoryName),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: nameAr,
              decoration: InputDecoration(labelText: l10n.categoryNameAr),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );

    if (saved == true && name.text.trim().isNotEmpty) {
      final dao = ref.read(productsDaoProvider);
      if (existing == null) {
        await dao.createCategory(name: name.text, nameAr: nameAr.text);
      } else {
        await dao.renameCategory(
          id: existing.id,
          name: name.text,
          nameAr: nameAr.text,
        );
      }
      ref.invalidate(categoriesProvider);
    }

    name.dispose();
    nameAr.dispose();
  }
}
