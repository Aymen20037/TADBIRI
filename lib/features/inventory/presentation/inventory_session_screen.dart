import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/values/quantity.dart';
import '../../../shared/widgets/app_card.dart';
import '../../products/presentation/products_providers.dart';
import '../domain/inventory.dart';

/// Session d'inventaire : comptage physique puis cloture avec ecarts.
class InventorySessionScreen extends ConsumerWidget {
  const InventorySessionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(inventorySessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.inventoryTitle)),
      body: session.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text(l10n.errorTitle)),
        data: (value) => value == null
            ? _StartView(ref: ref)
            : _SessionView(session: value, parentRef: ref),
      ),
    );
  }
}

class _StartView extends StatelessWidget {
  const _StartView({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.fact_check_outlined,
              size: 56,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.inventoryTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.inventoryStartConfirm,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(l10n.inventoryStart),
                    content: Text(l10n.inventoryStartConfirm),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: Text(l10n.commonCancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text(l10n.commonContinue),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) {
                  return;
                }
                await ref.read(inventoryServiceProvider).start();
                ref.invalidate(inventorySessionProvider);
              },
              child: Text(l10n.inventoryStart),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionView extends StatefulWidget {
  const _SessionView({required this.session, required this.parentRef});

  final InventorySessionView session;
  final WidgetRef parentRef;

  @override
  State<_SessionView> createState() => _SessionViewState();
}

class _SessionViewState extends State<_SessionView> {
  final Map<String, TextEditingController> _controllers = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final entry in widget.session.entries) {
      _controllers[entry.entryId] = TextEditingController(
        text: entry.countedQtyMilli == null
            ? ''
            : Quantity(entry.countedQtyMilli!).format(),
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _close() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.inventoryClose),
        content: Text(l10n.inventoryConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.inventoryClose),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _busy = true);
    final service = widget.parentRef.read(inventoryServiceProvider);

    for (final entry in widget.session.entries) {
      final text = _controllers[entry.entryId]?.text.trim() ?? '';
      Quantity? counted;
      if (text.isNotEmpty) {
        try {
          counted = Quantity.parse(text);
        } on FormatException {
          counted = null;
        }
      }
      await service.saveCount(entry.entryId, counted);
    }

    await service.close();

    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    widget.parentRef.invalidate(inventorySessionProvider);
    widget.parentRef.invalidate(stockAlertsProvider);
    widget.parentRef.invalidate(stockHistoryProvider);
    widget.parentRef.invalidate(productsProvider);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.inventoryClosed)));
    Navigator.of(context).pop();
  }

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.inventoryCancel),
        content: Text(l10n.inventoryConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.inventoryCancel),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await widget.parentRef.read(inventoryServiceProvider).cancel();
    widget.parentRef.invalidate(inventorySessionProvider);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final session = widget.session;
    final counted = _controllers.values
        .where((controller) => controller.text.trim().isNotEmpty)
        .length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${session.number} · ${l10n.inventoryInProgress}',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                l10n.inventoryProgress(counted, session.entries.length),
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
        Expanded(
          child: session.entries.isEmpty
              ? Center(child: Text(l10n.inventoryEmpty))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  itemCount: session.entries.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final entry = session.entries[index];
                    return AppCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(entry.productName),
                                Text(
                                  '${l10n.inventoryTheoretical} : ${Quantity(entry.systemQtyMilli).format()}',
                                  style: theme.textTheme.labelMedium,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 96,
                            child: TextField(
                              controller: _controllers[entry.entryId],
                              textAlign: TextAlign.end,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: l10n.inventoryCounted,
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : _cancel,
                  child: Text(l10n.inventoryCancel),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : _close,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.inventoryClose),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
