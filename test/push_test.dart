import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/labour/labour.dart';
import 'package:highrange_agri/market/market_repository.dart';
import 'package:highrange_agri/notify/push.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/app_state.dart';
import 'package:highrange_agri/state/user_role.dart';

const _kinds = [
  'quote_new',
  'quote_accepted',
  'lot_sold_price',
  'lot_new',
  'lot_new_pepper',
  'booking_new',
  'booking_closed',
  'task_new',
  'worker_reply',
  'advisor_reply',
  'case_new',
  'store_new',
  'store_approved',
  'group_ready',
  'group_placed',
  'announcement',
  'labour_offer',
  'labour_counter',
  'labour_accepted',
  'labour_declined',
  'labour_paid',
  'dryer_received',
  'dryer_delivered',
  'dryer_slot_new',
  'dryer_slot_reply',
  'dryer_new',
  'lot_closing',
  'lot_auto_closed',
  'gst_new',
  'gst_verified',
  'gst_rejected',
  'referral_joined',
  'support_new',
  'support_reply',
  'post_new',
  'todo_today',
  'history_photo',
  'history_request',
  'history_shared',
  'history_advice',
  'my_advisor_new',
  'my_advisor_ok',
  'my_advisor_no',
  'my_advisor_end',
  'my_advisor_still',
  'suggestion_new',
  'suggestion_done',
  'suggestion_no',
  'suggestion_msg',
  'suggestion_off',
  'suggestion_result',
  'price_alert',
  'weather_alert',
  'report_new',
  'report_closed',
  'staff_in',
  'staff_late',
  'staff_out',
  'staff_leave_new',
  'staff_leave_ok',
  'staff_leave_no',
  'staff_notice',
  'staff_payslip',
  'staff_paid',
];

/// The texts the send-push Edge Function uses, taken from the app.
Map<String, Object> _templates() => {
  'app': {for (final l in AppLang.values) l.code: tr('app.name', l)},
  for (final k in _kinds)
    k: {for (final l in AppLang.values) l.code: tr('n.$k', l)},
  'work': {
    for (final w in defaultWorkTypes)
      w.code: {for (final l in AppLang.values) l.code: w.name(l)},
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('send-push uses the same texts as the app', () {
    final file = File('supabase/functions/send-push/templates.json');
    final want = const JsonEncoder.withIndent('  ').convert(_templates());
    if (Platform.environment['UPDATE_PUSH_TEMPLATES'] == '1') {
      file.writeAsStringSync('$want\n');
    }
    for (final k in _kinds) {
      expect(stringEntry('n.$k'), isNotNull, reason: 'n.$k');
    }
    expect(
      file.readAsStringSync().trim(),
      want,
      reason: 'Run: UPDATE_PUSH_TEMPLATES=1 flutter test test/push_test.dart',
    );
  });

  test('push starts on login and stops on logout', () async {
    final push = NoPushService();
    final s = AppState(
      auth: DemoAuthService(),
      market: DemoMarketRepository(),
      isDemo: true,
      push: push,
    );
    const me = Profile(
      id: 'me',
      name: 'A',
      phone: '+919000000009',
      role: UserRole.planter,
      lang: 'ml',
    );
    s.setProfile(me);
    s.setProfile(me); // same user again: no second registration
    expect(push.starts, 1);
    await s.signOut();
    expect(push.stops, 1);
  });

  test('firebase settings are off unless given at build time', () {
    expect(FirebaseSettings.present, isFalse);
  });
}
