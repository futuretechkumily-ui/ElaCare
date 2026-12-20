import 'package:material_ui/material_ui.dart';

/// Kinds of login. Names match the `user_role` enum in the database.
/// The first six are picked by the user at sign-up. Advisor, admin and
/// officer are given only by an admin (see `staff_invites`, migration 0013).
enum UserRole {
  planter,
  storeOwner,
  buyer,
  worker,
  dryer,
  b2b,
  advisor,
  admin,
  officer,
}

extension UserRoleX on UserRole {
  /// Value stored in the database `profiles.role` column.
  String get dbValue => switch (this) {
    UserRole.planter => 'planter',
    UserRole.storeOwner => 'store_owner',
    UserRole.buyer => 'buyer',
    UserRole.worker => 'worker',
    UserRole.dryer => 'dryer',
    UserRole.b2b => 'b2b',
    UserRole.advisor => 'advisor',
    UserRole.admin => 'admin',
    UserRole.officer => 'officer',
  };

  /// Roles a new user may pick on the sign-up screen.
  bool get selfSignup => index <= UserRole.b2b.index;

  /// Advisor, admin or officer: added by an admin, never self-chosen.
  bool get isStaff => !selfSignup;

  /// May correct the Crop Doctor guide and answer cases as an expert
  /// (is_staff() in the database). Officers answer cases too.
  bool get isExpert => this == UserRole.advisor || this == UserRole.admin;

  /// Cardamom dealer or B2B buyer: both need a verified GST number.
  bool get isTrader => this == UserRole.buyer || this == UserRole.b2b;

  static UserRole? fromDb(String? v) {
    for (final r in UserRole.values) {
      if (r.dbValue == v) return r;
    }
    return null;
  }

  /// String-table key for the role's title.
  String get labelKey => 'role.$dbValue';

  Color get color => switch (this) {
    UserRole.planter => const Color(0xFF1E5B3A),
    UserRole.storeOwner => const Color(0xFF24507F),
    UserRole.buyer => const Color(0xFF5A3D0E),
    UserRole.worker => const Color(0xFF5A2F6E),
    UserRole.dryer => const Color(0xFF8A4B12),
    UserRole.b2b => const Color(0xFF3E4A8A),
    UserRole.advisor => const Color(0xFF0F6B6B),
    UserRole.admin => const Color(0xFF37474F),
    UserRole.officer => const Color(0xFF1B5E7A),
  };

  IconData get icon => switch (this) {
    UserRole.planter => Icons.eco_outlined,
    UserRole.storeOwner => Icons.storefront_outlined,
    UserRole.buyer => Icons.sell_outlined,
    UserRole.worker => Icons.groups_outlined,
    UserRole.dryer => Icons.local_fire_department_outlined,
    UserRole.b2b => Icons.local_shipping_outlined,
    UserRole.advisor => Icons.support_agent_outlined,
    UserRole.admin => Icons.admin_panel_settings_outlined,
    UserRole.officer => Icons.account_balance_outlined,
  };
}
