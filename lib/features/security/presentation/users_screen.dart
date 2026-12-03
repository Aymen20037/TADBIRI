import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/security/permissions.dart';
import '../../../core/security/pin_hasher.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../startup/application/app_session.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  late Future<List<User>> _users;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _users = ref.read(userAdministrationServiceProvider).list();
  }

  Future<void> _edit([User? user]) async {
    final result = await showDialog<_UserFormResult>(
      context: context,
      builder: (_) => _UserDialog(user: user),
    );
    if (result == null || !mounted) return;
    final actor =
        ref.read(appSessionProvider).currentUserId ??
        ref.read(appSessionProvider).adminUserId ??
        'user_admin';
    try {
      final service = ref.read(userAdministrationServiceProvider);
      if (user == null) {
        await service.create(
          fullName: result.fullName,
          username: result.username,
          pin: result.pin!,
          role: result.role,
          actorUserId: actor,
        );
      } else {
        await service.update(
          user: user,
          fullName: result.fullName,
          username: result.username,
          role: result.role,
          isActive: result.isActive,
          actorUserId: actor,
        );
        if (result.pin != null && result.pin!.isNotEmpty) {
          await service.resetPin(
            user: user,
            pin: result.pin!,
            actorUserId: actor,
          );
        }
      }
      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.securityUserSaved)));
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.securityUsers)),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _edit,
      icon: const Icon(Icons.person_add_outlined),
      label: Text(context.l10n.securityUserNew),
    ),
    body: FutureBuilder<List<User>>(
      future: _users,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: snapshot.data!.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final user = snapshot.data![index];
            return AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(user.fullName.characters.first.toUpperCase()),
                ),
                title: Text(user.fullName),
                subtitle: Text(
                  '${_roleLabel(context, UserRole.fromDb(user.role))}'
                  '${user.username == null ? '' : ' · ${user.username}'}',
                ),
                trailing: user.isActive
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : const Icon(Icons.block, color: Colors.red),
                onTap: () => _edit(user),
              ),
            );
          },
        );
      },
    ),
  );
}

class _UserFormResult {
  const _UserFormResult({
    required this.fullName,
    required this.username,
    required this.pin,
    required this.role,
    required this.isActive,
  });
  final String fullName;
  final String? username;
  final String? pin;
  final UserRole role;
  final bool isActive;
}

class _UserDialog extends StatefulWidget {
  const _UserDialog({this.user});
  final User? user;

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  late final TextEditingController name;
  late final TextEditingController username;
  final pin = TextEditingController();
  late UserRole role;
  late bool active;
  String? error;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.user?.fullName);
    username = TextEditingController(text: widget.user?.username);
    role = UserRole.fromDb(widget.user?.role ?? UserRole.employee.dbValue);
    active = widget.user?.isActive ?? true;
  }

  @override
  void dispose() {
    name.dispose();
    username.dispose();
    pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.user == null
          ? context.l10n.securityUserNew
          : context.l10n.securityUserEdit,
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            decoration: InputDecoration(
              labelText: context.l10n.securityUserName,
            ),
          ),
          TextField(
            controller: username,
            decoration: InputDecoration(
              labelText: context.l10n.securityUsername,
            ),
          ),
          TextField(
            controller: pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: PinHasher.maxLength,
            decoration: InputDecoration(
              labelText: widget.user == null
                  ? context.l10n.securityUserPin
                  : context.l10n.securityUserNewPin,
            ),
          ),
          DropdownButtonFormField<UserRole>(
            initialValue: role,
            decoration: InputDecoration(labelText: context.l10n.securityRole),
            items: [
              for (final value in UserRole.values)
                DropdownMenuItem(
                  value: value,
                  child: Text(_roleLabel(context, value)),
                ),
            ],
            onChanged: (value) => role = value ?? role,
          ),
          if (widget.user != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.l10n.securityUserActive),
              value: active,
              onChanged: (value) => setState(() => active = value),
            ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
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
          final pinValue = pin.text.trim();
          if (name.text.trim().isEmpty ||
              (widget.user == null && !PinHasher.isValidPin(pinValue)) ||
              (pinValue.isNotEmpty && !PinHasher.isValidPin(pinValue))) {
            setState(() => error = context.l10n.securityUserInvalid);
            return;
          }
          Navigator.pop(
            context,
            _UserFormResult(
              fullName: name.text,
              username: username.text,
              pin: pinValue.isEmpty ? null : pinValue,
              role: role,
              isActive: active,
            ),
          );
        },
        child: Text(context.l10n.commonSave),
      ),
    ],
  );
}

String _roleLabel(BuildContext context, UserRole role) => switch (role) {
  UserRole.admin => context.l10n.securityRoleAdmin,
  UserRole.manager => context.l10n.securityRoleManager,
  UserRole.cashier => context.l10n.securityRoleCashier,
  UserRole.employee => context.l10n.securityRoleEmployee,
};
