import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/security/permissions.dart';

void main() {
  test('administrateur dispose de toutes les permissions', () {
    for (final permission in AppPermission.values) {
      expect(RolePermissions.allows('admin', permission), isTrue);
    }
  });

  test(
    'caissier ne peut pas administrer les utilisateurs ni les sauvegardes',
    () {
      expect(RolePermissions.allows('cashier', AppPermission.sales), isTrue);
      expect(RolePermissions.allows('cashier', AppPermission.cash), isTrue);
      expect(
        RolePermissions.allows('cashier', AppPermission.manageUsers),
        isFalse,
      );
      expect(
        RolePermissions.allows('cashier', AppPermission.backupRestore),
        isFalse,
      );
    },
  );
}
