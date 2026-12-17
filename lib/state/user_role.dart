import 'package:material_ui/material_ui.dart';

/// Kinds of login. Names match the `user_role` enum in the database.
/// The first five are picked by the user at sign-up. Advisor and admin are
/// given only by an admin (see `staff_invites`, migration 0013).
enum UserRole { planter, storeOwner, buyer, worker, dryer, advisor, admin }

extension UserRoleX on UserRole {
  /// Value stored in the database `profiles.role` column.
  String get dbValue => switch (this) {
    UserRole.planter => 'planter',
    UserRole.storeOwner => 'store_owner',
    UserRole.buyer => 'buyer',
    UserRole.worker => 'worker',
    UserRole.dryer => 'dryer',
    UserRole.advisor => 'advisor',
    UserRole.admin => 'admin',
  };

  /// Roles a new user may pick on the sign-up screen.
  bool get selfSignup => index <= UserRole.dryer.index;

  /// Advisor or admin: added by an admin, never self-chosen.
  bool get isStaff => !selfSignup;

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
    UserRole.advisor => const Color(0xFF0F6B6B),
    UserRole.admin => const Color(0xFF37474F),
  };

  IconData get icon => switch (this) {
    UserRole.planter => Icons.eco_outlined,
    UserRole.storeOwner => Icons.storefront_outlined,
    UserRole.buyer => Icons.sell_outlined,
    UserRole.worker => Icons.groups_outlined,
    UserRole.dryer => Icons.local_fire_department_outlined,
    UserRole.advisor => Icons.support_agent_outlined,
    UserRole.admin => Icons.admin_panel_settings_outlined,
  };
}
