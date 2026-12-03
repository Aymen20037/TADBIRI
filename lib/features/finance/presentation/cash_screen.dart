import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/values/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../domain/finance.dart';
import 'finance_providers.dart';

class CashScreen extends ConsumerWidget {
  const CashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(openCashSessionProvider);
    final history = ref.watch(cashSessionsProvider);
    final currency = ref.watch(currencySymbolProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.moreCash)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(openCashSessionProvider);
          ref.invalidate(cashSessionsProvider);
          await ref.read(openCashSessionProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            open.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline,
                title: context.l10n.errorTitle,
                body: error.toString(),
              ),
              data: (session) => session == null
                  ? _ClosedCard(onOpen: () => _open(context, ref))
                  : _OpenCard(
                      session: session,
                      currency: currency,
                      onMovement: () => _movement(context, ref),
                      onClose: () => _close(context, ref, session),
                    ),
            ),
            const SizedBox(height: 20),
            Text(
              context.l10n.cashHistory,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            history.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => Text(error.toString()),
              data: (items) => Column(
                children: [
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.number),
                          subtitle: Text(
                            DateFormat.yMd(
                              Localizations.localeOf(context).toString(),
                            ).add_Hm().format(item.openedAt),
                          ),
                          trailing: Text(
                            Money(
                              item.expectedClosingCentimes ??
                                  item.expectedNowCentimes,
                            ).format(symbol: currency),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final result = await _amountDialog(
      context,
      title: context.l10n.cashOpen,
      amountLabel: context.l10n.cashOpeningFund,
    );
    if (result == null) return;
    if (!context.mounted) return;
    await _run(
      context,
      () => ref
          .read(financeServiceProvider)
          .openCash(openingCentimes: result.amount, note: result.note),
    );
    _refresh(ref);
  }

  Future<void> _movement(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<({int amount, String? note, String type})>(
      context: context,
      builder: (dialogContext) => const _MovementDialog(),
    );
    if (result == null) return;
    if (!context.mounted) return;
    await _run(
      context,
      () => ref
          .read(financeServiceProvider)
          .addCashMovement(
            type: result.type,
            amountCentimes: result.amount,
            note: result.note,
          ),
    );
    _refresh(ref);
  }

  Future<void> _close(
    BuildContext context,
    WidgetRef ref,
    CashSessionSummary session,
  ) async {
    final result = await _amountDialog(
      context,
      title: context.l10n.cashClose,
      amountLabel: context.l10n.cashCounted,
      initialCentimes: session.expectedNowCentimes,
    );
    if (result == null) return;
    if (!context.mounted) return;
    await _run(
      context,
      () => ref
          .read(financeServiceProvider)
          .closeCash(countedCentimes: result.amount, note: result.note),
    );
    _refresh(ref);
  }

  void _refresh(WidgetRef ref) {
    ref.invalidate(openCashSessionProvider);
    ref.invalidate(cashSessionsProvider);
    ref.invalidate(financeOverviewProvider);
  }
}

class _ClosedCard extends StatelessWidget {
  const _ClosedCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: context.l10n.cashNoSession,
          body: context.l10n.cashNoSessionBody,
        ),
        FilledButton.icon(
          onPressed: onOpen,
          icon: const Icon(Icons.lock_open_outlined),
          label: Text(context.l10n.cashOpen),
        ),
      ],
    ),
  );
}

class _OpenCard extends StatelessWidget {
  const _OpenCard({
    required this.session,
    required this.currency,
    required this.onMovement,
    required this.onClose,
  });
  final CashSessionSummary session;
  final String currency;
  final VoidCallback onMovement;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(session.number, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        _line(context.l10n.cashOpeningFund, session.openingCentimes),
        _line(context.l10n.cashExpected, session.expectedNowCentimes),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: onMovement,
              icon: const Icon(Icons.swap_vert),
              label: Text(context.l10n.cashMovement),
            ),
            FilledButton.icon(
              onPressed: onClose,
              icon: const Icon(Icons.lock_outline),
              label: Text(context.l10n.cashClose),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _line(String label, int amount) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(Money(amount).format(symbol: currency)),
      ],
    ),
  );
}

class _MovementDialog extends StatefulWidget {
  const _MovementDialog();
  @override
  State<_MovementDialog> createState() => _MovementDialogState();
}

class _MovementDialogState extends State<_MovementDialog> {
  final amount = TextEditingController();
  final note = TextEditingController();
  String type = 'deposit_in';

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l10n.cashMovement),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'deposit_in',
                label: Text(context.l10n.cashDeposit),
              ),
              ButtonSegment(
                value: 'withdrawal_out',
                label: Text(context.l10n.cashWithdrawal),
              ),
            ],
            selected: {type},
            onSelectionChanged: (value) => setState(() => type = value.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: context.l10n.financeAmount),
          ),
          TextField(
            controller: note,
            decoration: InputDecoration(labelText: context.l10n.financeNote),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.commonCancel),
      ),
      FilledButton(
        onPressed: () {
          try {
            final parsed = Money.parse(amount.text).centimes;
            if (parsed <= 0) return;
            Navigator.pop(context, (
              amount: parsed,
              note: note.text,
              type: type,
            ));
          } on FormatException {
            return;
          }
        },
        child: Text(context.l10n.financeSave),
      ),
    ],
  );
}

Future<({int amount, String? note})?> _amountDialog(
  BuildContext context, {
  required String title,
  required String amountLabel,
  int? initialCentimes,
}) => showDialog<({int amount, String? note})>(
  context: context,
  builder: (_) => _AmountDialog(
    title: title,
    amountLabel: amountLabel,
    initialCentimes: initialCentimes,
  ),
);

class _AmountDialog extends StatefulWidget {
  const _AmountDialog({
    required this.title,
    required this.amountLabel,
    this.initialCentimes,
  });

  final String title;
  final String amountLabel;
  final int? initialCentimes;

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  late final TextEditingController amount;
  final note = TextEditingController();

  @override
  void initState() {
    super.initState();
    amount = TextEditingController(
      text: widget.initialCentimes == null
          ? ''
          : Money(widget.initialCentimes!).format(withSymbol: false),
    );
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: widget.amountLabel),
        ),
        TextField(
          controller: note,
          decoration: InputDecoration(labelText: context.l10n.financeNote),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.commonCancel),
      ),
      FilledButton(
        onPressed: () {
          try {
            final parsed = Money.parse(amount.text).centimes;
            if (parsed < 0) return;
            Navigator.pop(context, (amount: parsed, note: note.text));
          } on FormatException {
            return;
          }
        },
        child: Text(context.l10n.financeSave),
      ),
    ],
  );
}

Future<void> _run(
  BuildContext context,
  Future<Object?> Function() action,
) async {
  try {
    await action();
  } on Object catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}
