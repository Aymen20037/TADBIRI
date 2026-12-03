import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';

class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final future = Future.wait([
      ref.read(auditDaoProvider).recent(limit: 500),
      ref.read(usersDaoProvider).allUsers(),
    ]);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.securityAudit)),
      body: FutureBuilder<List<Object>>(
        future: future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final users = {
            for (final user in snapshot.data![1] as List<User>)
              user.id: user.fullName,
          };
          final normalized = query.trim().toLowerCase();
          final logs = (snapshot.data![0] as List<AuditLog>)
              .where(
                (log) =>
                    normalized.isEmpty ||
                    log.action.toLowerCase().contains(normalized) ||
                    (log.entityType ?? '').toLowerCase().contains(normalized) ||
                    (users[log.userId] ?? '').toLowerCase().contains(
                      normalized,
                    ),
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: context.l10n.securityAuditSearch,
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => query = value),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final log in logs) ...[
                AppCard(
                  padding: EdgeInsets.zero,
                  child: ExpansionTile(
                    leading: const Icon(Icons.history),
                    title: Text(log.action),
                    subtitle: Text(
                      '${users[log.userId] ?? context.l10n.securitySystem} · '
                      '${DateFormat.yMd(Localizations.localeOf(context).toString()).add_Hm().format(DateTime.fromMillisecondsSinceEpoch(log.occurredAt))}',
                    ),
                    childrenPadding: const EdgeInsets.all(AppSpacing.md),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (log.entityType != null)
                        Text('${log.entityType} · ${log.entityId ?? '-'}'),
                      if (log.beforeJson != null) ...[
                        const SizedBox(height: 8),
                        SelectableText(
                          '${context.l10n.securityBefore}: ${log.beforeJson}',
                        ),
                      ],
                      if (log.afterJson != null) ...[
                        const SizedBox(height: 8),
                        SelectableText(
                          '${context.l10n.securityAfter}: ${log.afterJson}',
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}
