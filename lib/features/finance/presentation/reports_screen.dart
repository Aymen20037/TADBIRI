import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/utils/dates.dart';
import '../../../core/values/money.dart';
import '../../../core/values/quantity.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../documents/presentation/documents_providers.dart';
import '../../products/presentation/products_providers.dart';
import '../domain/finance.dart';
import 'finance_providers.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});
  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime? from;
  DateTime? to;
  bool exporting = false;
  String? categoryId;

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(financeOverviewProvider);
    final currency = ref.watch(currencySymbolProvider);
    final categories = ref.watch(categoriesProvider).asData?.value ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.financeReports),
        actions: [
          IconButton(
            tooltip: context.l10n.reportExportXlsx,
            onPressed: exporting ? null : _export,
            icon: exporting
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_download_outlined),
          ),
        ],
      ),
      body: overview.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: context.l10n.errorTitle,
          body: error.toString(),
        ),
        data: (data) => FutureBuilder<List<List<ProductPerformance>>>(
          future: Future.wait([
            ref
                .read(financeServiceProvider)
                .productPerformance(
                  fromDate: from == null ? null : businessDateOf(from!),
                  toDate: to == null ? null : businessDateOf(to!),
                  categoryId: categoryId,
                ),
            ref
                .read(financeServiceProvider)
                .productPerformance(
                  fromDate: from == null ? null : businessDateOf(from!),
                  toDate: to == null ? null : businessDateOf(to!),
                  categoryId: categoryId,
                  ascending: true,
                ),
          ]),
          builder: (context, snapshot) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(financeOverviewProvider);
              setState(() {});
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 600;
                    final fromButton = OutlinedButton.icon(
                      onPressed: () => _pickDate(true),
                      icon: const Icon(Icons.date_range),
                      label: Text(
                        from == null
                            ? context.l10n.reportFromDate
                            : _date(from!),
                      ),
                    );
                    final toButton = OutlinedButton.icon(
                      onPressed: () => _pickDate(false),
                      icon: const Icon(Icons.event),
                      label: Text(
                        to == null ? context.l10n.reportToDate : _date(to!),
                      ),
                    );
                    final categoryFilter = SizedBox(
                      width: compact ? constraints.maxWidth : 220,
                      child: DropdownButtonFormField<String?>(
                        initialValue: categoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            child: Text(
                              context.l10n.reportAllCategories,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          for (final category in categories)
                            DropdownMenuItem<String?>(
                              value: category.id,
                              child: Text(
                                category.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => categoryId = value),
                      ),
                    );
                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(child: fromButton),
                              const SizedBox(width: 8),
                              Expanded(child: toButton),
                            ],
                          ),
                          const SizedBox(height: 8),
                          categoryFilter,
                        ],
                      );
                    }
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [fromButton, categoryFilter, toButton],
                    );
                  },
                ),
                const SizedBox(height: 12),
                _ReportValue(
                  context.l10n.financeSales,
                  data.salesCentimes,
                  currency,
                ),
                _ReportValue(
                  context.l10n.financePurchases,
                  data.purchasesCentimes,
                  currency,
                ),
                _ReportValue(
                  context.l10n.financeExpenses,
                  data.expensesCentimes,
                  currency,
                ),
                _ReportValue(
                  context.l10n.financeGrossProfit,
                  data.grossProfitCentimes,
                  currency,
                ),
                _ReportValue(
                  context.l10n.financeNetResult,
                  data.grossProfitCentimes - data.expensesCentimes,
                  currency,
                ),
                _ReportValue(
                  context.l10n.financeReceivables,
                  data.receivablesCentimes,
                  currency,
                ),
                _ReportValue(
                  context.l10n.financePayables,
                  data.payablesCentimes,
                  currency,
                ),
                const SizedBox(height: 16),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator()
                else if (snapshot.hasError)
                  Text(snapshot.error.toString())
                else ...[
                  _Ranking(
                    title: context.l10n.reportTopProducts,
                    items: snapshot.data![0],
                    currency: currency,
                  ),
                  const SizedBox(height: 16),
                  _Ranking(
                    title: context.l10n.reportFlopProducts,
                    items: snapshot.data![1],
                    currency: currency,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(bool start) async {
    final value = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDate: (start ? from : to) ?? DateTime.now(),
    );
    if (value != null) setState(() => start ? from = value : to = value);
  }

  Future<void> _export() async {
    setState(() => exporting = true);
    try {
      final bytes = await ref.read(exportServiceProvider).buildWorkbook();
      if (!mounted) return;
      final path = await FilePicker.saveFile(
        dialogTitle: context.l10n.reportExportXlsx,
        fileName:
            'tadbiri-export-${DateTime.now().toIso8601String().substring(0, 10)}.xlsx',
        bytes: bytes,
      );
      if (path != null && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.reportExported)));
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _Ranking extends StatelessWidget {
  const _Ranking({
    required this.title,
    required this.items,
    required this.currency,
  });
  final String title;
  final List<ProductPerformance> items;
  final String currency;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (var index = 0; index < items.length; index++)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 15, child: Text('${index + 1}')),
            title: Text(items[index].productName),
            subtitle: Text(
              '${context.l10n.reportQuantity}: '
              '${Quantity(items[index].quantityMilli).format()} · '
              '${context.l10n.reportMargin}: '
              '${Money(items[index].marginCentimes).format(symbol: currency)}',
            ),
            trailing: Text(
              Money(items[index].revenueCentimes).format(symbol: currency),
            ),
          ),
      ],
    ),
  );
}

class _ReportValue extends StatelessWidget {
  const _ReportValue(this.label, this.value, this.currency);
  final String label;
  final int value;
  final String currency;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: AppCard(
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            Money(value).format(symbol: currency),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    ),
  );
}
