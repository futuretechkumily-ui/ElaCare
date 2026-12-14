import 'package:material_ui/material_ui.dart';

/// The four kinds of login. Names match the `user_role` enum in the database.
enum UserRole { planter, storeOwner, buyer, worker }

extension UserRoleX on UserRole {
  /// Value stored in the database `profiles.role` column.
  String get dbValue => switch (this) {
        UserRole.planter => 'planter',
        UserRole.storeOwner => 'store_owner',
        UserRole.buyer => 'buyer',
        UserRole.worker => 'worker',
      };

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
      };

  IconData get icon => switch (this) {
        UserRole.planter => Icons.eco_outlined,
        UserRole.storeOwner => Icons.storefront_outlined,
        UserRole.buyer => Icons.sell_outlined,
        UserRole.worker => Icons.groups_outlined,
      };
}
