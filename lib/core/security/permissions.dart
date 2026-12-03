enum AppPermission {
  dashboard,
  sales,
  purchases,
  catalog,
  inventory,
  parties,
  cash,
  expenses,
  documents,
  reports,
  settings,
  manageUsers,
  viewAudit,
  backupRestore,
  manageLicense,
}

enum UserRole {
  admin('admin'),
  manager('manager'),
  cashier('cashier'),
  employee('employee');

  const UserRole(this.dbValue);
  final String dbValue;

  static UserRole fromDb(String value) => values.firstWhere(
    (role) => role.dbValue == value,
    orElse: () => employee,
  );
}

abstract final class RolePermissions {
  static const Set<AppPermission> _admin = {...AppPermission.values};

  static const Set<AppPermission> _manager = {
    AppPermission.dashboard,
    AppPermission.sales,
    AppPermission.purchases,
    AppPermission.catalog,
    AppPermission.inventory,
    AppPermission.parties,
    AppPermission.cash,
    AppPermission.expenses,
    AppPermission.documents,
    AppPermission.reports,
    AppPermission.settings,
    AppPermission.viewAudit,
    AppPermission.backupRestore,
  };

  static const Set<AppPermission> _cashier = {
    AppPermission.dashboard,
    AppPermission.sales,
    AppPermission.parties,
    AppPermission.cash,
    AppPermission.documents,
  };

  static const Set<AppPermission> _employee = {
    AppPermission.dashboard,
    AppPermission.catalog,
    AppPermission.inventory,
  };

  static Set<AppPermission> forRole(String role) =>
      switch (UserRole.fromDb(role)) {
        UserRole.admin => _admin,
        UserRole.manager => _manager,
        UserRole.cashier => _cashier,
        UserRole.employee => _employee,
      };

  static bool allows(String role, AppPermission permission) =>
      forRole(role).contains(permission);
}
