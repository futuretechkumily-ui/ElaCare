import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';

/// What a rating or complaint is about (migration 0043).
enum TrustContext { deal, booking, dryer, labour, post, other }

/// Reasons a user can pick when complaining.
const reportReasons = [
  'fraud',
  'no_show',
  'quality',
  'payment',
  'abuse',
  'other',
];

/// Average stars of one person.
class RatingSummary {
  const RatingSummary({required this.stars, required this.count});
  final double stars;
  final int count;
  static const none = RatingSummary(stars: 0, count: 0);
}

/// A complaint as the admin sees it.
class UserReport {
  const UserReport({
    required this.id,
    required this.reason,
    required this.context,
    required this.createdAt,
    required this.open,
    this.reporterName,
    this.reporterPhone,
    this.targetId,
    this.targetName,
    this.targetPhone,
    this.ref,
    this.note,
    this.adminNote,
  });
  final String id;
  final String reason;
  final String context;
  final DateTime createdAt;
  final bool open;
  final String? reporterName;
  final String? reporterPhone;
  final String? targetId;
  final String? targetName;
  final String? targetPhone;
  final String? ref;
  final String? note;
  final String? adminNote;
}

/// Tax invoice of a B2B deal, as the database works it out.
class DealInvoice {
  const DealInvoice({
    required this.number,
    required this.date,
    required this.lot,
    required this.grade,
    required this.kg,
    required this.rate,
    required this.hsn,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.total,
    required this.sellerName,
    required this.sellerGstin,
    required this.sellerPlace,
    required this.buyerName,
    required this.buyerGstin,
  });
  final String number;
  final DateTime date;
  final String lot;
  final String grade;
  final double kg;
  final double rate;
  final String hsn;
  final double taxable;
  final double cgst;
  final double sgst;
  final double igst;
  final double total;
  final String sellerName;
  final String sellerGstin;
  final String sellerPlace;
  final String buyerName;
  final String buyerGstin;

  bool get interState => igst > 0;

  factory DealInvoice.fromJson(Map<String, dynamic> j) {
    double n(Object? v) => (v as num?)?.toDouble() ?? 0;
    final s = Map<String, dynamic>.from(j['seller'] as Map? ?? const {});
    final b = Map<String, dynamic>.from(j['buyer'] as Map? ?? const {});
    return DealInvoice(
      number: '${j['number']}',
      date: DateTime.parse('${j['date']}'),
      lot: '${j['lot'] ?? ''}',
      grade: '${j['grade'] ?? ''}',
      kg: n(j['kg']),
      rate: n(j['rate']),
      hsn: '${j['hsn'] ?? '0908 31'}',
      taxable: n(j['taxable']),
      cgst: n(j['cgst']),
      sgst: n(j['sgst']),
      igst: n(j['igst']),
      total: n(j['total']),
      sellerName: '${s['name'] ?? ''}',
      sellerGstin: '${s['gstin'] ?? ''}',
      sellerPlace: '${s['place'] ?? ''}',
      buyerName: '${b['name'] ?? ''}',
      buyerGstin: '${b['gstin'] ?? ''}',
    );
  }

  /// Works out the tax the same way as deal_invoice() (5% GST; CGST+SGST
  /// in one state, IGST between states).
  static DealInvoice compute({
    required String number,
    required DateTime date,
    required String lot,
    required String grade,
    required double kg,
    required double rate,
    required String sellerName,
    required String sellerGstin,
    required String sellerPlace,
    required String buyerName,
    required String buyerGstin,
  }) {
    double r2(double v) => (v * 100).roundToDouble() / 100;
    final taxable = r2(kg * rate);
    final same =
        sellerGstin.length >= 2 &&
        buyerGstin.length >= 2 &&
        sellerGstin.substring(0, 2) == buyerGstin.substring(0, 2);
    final half = same ? r2(taxable * 0.025) : 0.0;
    final igst = same ? 0.0 : r2(taxable * 0.05);
    return DealInvoice(
      number: number,
      date: date,
      lot: lot,
      grade: grade,
      kg: kg,
      rate: rate,
      hsn: '0908 31',
      taxable: taxable,
      cgst: half,
      sgst: half,
      igst: igst,
      total: r2(taxable + 2 * half + igst),
      sellerName: sellerName,
      sellerGstin: sellerGstin,
      sellerPlace: sellerPlace,
      buyerName: buyerName,
      buyerGstin: buyerGstin,
    );
  }
}

/// Ratings, complaints and B2B invoices.
abstract class TrustRepository {
  /// Rates the other person in a deal / booking / dryer account.
  /// Throws StateError('not_allowed') when there was no such business.
  Future<void> rate(
    Profile me,
    TrustContext context,
    String ref,
    int stars, {
    String? comment,
  });

  /// Stars I gave earlier (null = not rated yet).
  Future<int?> myRating(Profile me, TrustContext context, String ref);

  Future<Map<String, RatingSummary>> summaries(List<String> userIds);

  Future<void> report(
    Profile me, {
    String? targetId,
    required TrustContext context,
    String? ref,
    required String reason,
    String? note,
  });

  Future<List<UserReport>> adminReports({bool open = true});
  Future<void> closeReport(String id, String note);

  Future<DealInvoice> invoice(Profile me, String quoteId);
}

class DemoTrustRepository implements TrustRepository {
  final Map<(String, TrustContext, String), (String, int)> _ratings = {};
  final List<UserReport> _reports = [];
  final Map<String, DealInvoice> _invoices = {};
  int _next = 1;

  /// Demo stars for the sample people, so lists show something.
  static const _sample = {
    'demo-Malanadu Spices': RatingSummary(stars: 4.6, count: 23),
    'demo-Bodi Cardamom Traders': RatingSummary(stars: 4.1, count: 9),
    'demo-dealer-bodi': RatingSummary(stars: 4.4, count: 12),
  };

  @override
  Future<void> rate(
    Profile me,
    TrustContext context,
    String ref,
    int stars, {
    String? comment,
  }) async {
    if (stars < 1 || stars > 5) throw StateError('bad_stars');
    // The demo trusts the screen: the other person is the ref's owner.
    _ratings[(me.id, context, ref)] = ('demo-other-$ref', stars);
  }

  @override
  Future<int?> myRating(Profile me, TrustContext context, String ref) async =>
      _ratings[(me.id, context, ref)]?.$2;

  @override
  Future<Map<String, RatingSummary>> summaries(List<String> userIds) async => {
    for (final id in userIds)
      if (_sample[id] != null) id: _sample[id]!,
  };

  @override
  Future<void> report(
    Profile me, {
    String? targetId,
    required TrustContext context,
    String? ref,
    required String reason,
    String? note,
  }) async {
    if (targetId == me.id) throw StateError('not_allowed');
    _reports.insert(
      0,
      UserReport(
        id: 'r${_next++}',
        reason: reason,
        context: context.name,
        createdAt: DateTime.now(),
        open: true,
        reporterName: me.name,
        targetId: targetId,
        targetName: targetId,
        ref: ref,
        note: note,
      ),
    );
  }

  @override
  Future<List<UserReport>> adminReports({bool open = true}) async => [
    for (final r in _reports)
      if (r.open == open) r,
  ];

  @override
  Future<void> closeReport(String id, String note) async {
    final i = _reports.indexWhere((r) => r.id == id);
    if (i < 0) return;
    final r = _reports[i];
    _reports[i] = UserReport(
      id: r.id,
      reason: r.reason,
      context: r.context,
      createdAt: r.createdAt,
      open: false,
      reporterName: r.reporterName,
      reporterPhone: r.reporterPhone,
      targetId: r.targetId,
      targetName: r.targetName,
      targetPhone: r.targetPhone,
      ref: r.ref,
      note: r.note,
      adminNote: note,
    );
  }

  @override
  Future<DealInvoice> invoice(Profile me, String quoteId) async =>
      _invoices[quoteId] ??= DealInvoice.compute(
        number: 'EC/26-27/${(_invoices.length + 1).toString().padLeft(4, '0')}',
        date: DateTime.now(),
        lot: 'EC-2001',
        grade: '8 mm bold',
        kg: 500,
        rate: 2700,
        sellerName: 'Bodi Spices',
        sellerGstin: '33AAPFU0939F1Z9',
        sellerPlace: 'Bodinayakanur',
        buyerName: 'Delhi Spice House',
        buyerGstin: '07AAPFU0939F1ZT',
      );
}

class SupabaseTrustRepository implements TrustRepository {
  SupabaseTrustRepository(this._db);
  final SupabaseClient _db;

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on PostgrestException catch (e) {
      for (final c in ['not_allowed', 'bad_stars', 'report_limit']) {
        if (e.message.contains(c)) throw StateError(c);
      }
      rethrow;
    }
  }

  @override
  Future<void> rate(
    Profile me,
    TrustContext context,
    String ref,
    int stars, {
    String? comment,
  }) => _call(
    () => _db.rpc(
      'rate_user',
      params: {
        'p_context': context.name,
        'p_ref': ref,
        'p_stars': stars,
        'p_comment': comment,
      },
    ),
  );

  @override
  Future<int?> myRating(Profile me, TrustContext context, String ref) async {
    final v = await _db.rpc(
      'my_rating',
      params: {'p_context': context.name, 'p_ref': ref},
    );
    return (v as num?)?.toInt();
  }

  @override
  Future<Map<String, RatingSummary>> summaries(List<String> userIds) async {
    final ids = [
      for (final id in userIds.toSet())
        if (RegExp(r'^[0-9a-f-]{36}$').hasMatch(id)) id,
    ];
    if (ids.isEmpty) return {};
    final rows = await _db.rpc('rating_summary', params: {'p_users': ids});
    return {
      for (final r in rows as List)
        r['user_id'] as String: RatingSummary(
          stars: (r['stars'] as num?)?.toDouble() ?? 0,
          count: (r['n'] as num?)?.toInt() ?? 0,
        ),
    };
  }

  @override
  Future<void> report(
    Profile me, {
    String? targetId,
    required TrustContext context,
    String? ref,
    required String reason,
    String? note,
  }) => _call(
    () => _db.rpc(
      'report_user',
      params: {
        'p_target': targetId,
        'p_context': context.name,
        'p_ref': ref,
        'p_reason': reason,
        'p_note': note,
      },
    ),
  );

  @override
  Future<List<UserReport>> adminReports({bool open = true}) async {
    final rows = await _db.rpc(
      'admin_reports',
      params: {'p_status': open ? 'open' : 'closed'},
    );
    return [
      for (final r in rows as List)
        UserReport(
          id: r['id'] as String,
          reason: (r['reason'] as String?) ?? 'other',
          context: (r['context'] as String?) ?? 'other',
          createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
          open: r['status'] == 'open',
          reporterName: r['reporter_name'] as String?,
          reporterPhone: r['reporter_phone'] as String?,
          targetId: r['target_id'] as String?,
          targetName: r['target_name'] as String?,
          targetPhone: r['target_phone'] as String?,
          ref: r['ref'] as String?,
          note: r['note'] as String?,
          adminNote: r['admin_note'] as String?,
        ),
    ];
  }

  @override
  Future<void> closeReport(String id, String note) =>
      _db.rpc('admin_close_report', params: {'p_id': id, 'p_note': note});

  @override
  Future<DealInvoice> invoice(Profile me, String quoteId) => _call(() async {
    final j = await _db.rpc('deal_invoice', params: {'p_quote': quoteId});
    return DealInvoice.fromJson(Map<String, dynamic>.from(j as Map));
  });
}
