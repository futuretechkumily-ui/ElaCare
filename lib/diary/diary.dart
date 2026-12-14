import 'package:supabase_flutter/supabase_flutter.dart';

import '../advisory/crop_calendar.dart';

/// Expense categories, then income categories.
enum DiaryCategory {
  fertilizer,
  pesticide,
  labour,
  irrigation,
  transport,
  drying,
  otherExpense,
  cardamomSale,
  pepperSale,
  otherIncome;

  bool get isIncome => index >= DiaryCategory.cardamomSale.index;
}

class DiaryEntry {
  const DiaryEntry({
    required this.id,
    required this.day,
    required this.category,
    required this.amount,
    this.crop,
    this.note = '',
  });

  final String id;
  final DateTime day;
  final DiaryCategory category;
  final double amount;
  final Crop? crop;
  final String note;

  bool get isIncome => category.isIncome;

  factory DiaryEntry.fromRow(Map<String, dynamic> r) => DiaryEntry(
    id: r['id'] as String,
    day: DateTime.parse(r['day'] as String),
    category:
        DiaryCategory.values.asNameMap()[r['category']] ??
        ((r['is_income'] as bool? ?? false)
            ? DiaryCategory.otherIncome
            : DiaryCategory.otherExpense),
    amount: (r['amount'] as num).toDouble(),
    crop: r['crop'] == null ? null : Crop.values.byName(r['crop'] as String),
    note: r['note'] as String? ?? '',
  );
}

/// Totals for one month.
class MonthSummary {
  MonthSummary(Iterable<DiaryEntry> entries) {
    for (final e in entries) {
      if (e.isIncome) {
        income += e.amount;
      } else {
        expense += e.amount;
        byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
      }
    }
  }
  double income = 0;
  double expense = 0;
  final Map<DiaryCategory, double> byCategory = {};
  double get balance => income - expense;
}

List<DiaryEntry> inMonth(List<DiaryEntry> all, DateTime month) => [
  for (final e in all)
    if (e.day.year == month.year && e.day.month == month.month) e,
];

abstract class DiaryRepository {
  /// Newest first.
  Future<List<DiaryEntry>> list(String planterId);
  Future<void> add(String planterId, DiaryEntry entry);
  Future<void> delete(String id);
}

class DemoDiaryRepository implements DiaryRepository {
  DemoDiaryRepository({DateTime? today}) : _today = today ?? DateTime.now();
  final DateTime _today;
  final Map<String, List<DiaryEntry>> _byPlanter = {};
  int _next = 1;

  List<DiaryEntry> _seed() {
    DateTime d(int daysAgo) => DateTime(
      _today.year,
      _today.month,
      _today.day,
    ).subtract(Duration(days: daysAgo));
    DiaryEntry e(int ago, DiaryCategory c, double a, String note) => DiaryEntry(
      id: 'seed-${_next++}',
      day: d(ago),
      category: c,
      amount: a,
      crop: Crop.cardamom,
      note: note,
    );
    return [
      e(1, DiaryCategory.labour, 4200, '6 workers × 700'),
      e(3, DiaryCategory.pesticide, 1250, 'Akomin 1 L'),
      e(5, DiaryCategory.cardamomSale, 49600, '20 kg × 2,480'),
      e(8, DiaryCategory.fertilizer, 3400, 'NPK 17:17:17, 2 bags'),
      e(12, DiaryCategory.drying, 1800, 'Dryer firewood'),
      e(35, DiaryCategory.labour, 8400, 'Harvest round'),
      e(38, DiaryCategory.cardamomSale, 61500, '25 kg × 2,460'),
    ];
  }

  List<DiaryEntry> _of(String p) => _byPlanter.putIfAbsent(p, _seed);

  @override
  Future<List<DiaryEntry>> list(String planterId) async =>
      List.of(_of(planterId))..sort((a, b) => b.day.compareTo(a.day));

  @override
  Future<void> add(String planterId, DiaryEntry entry) async =>
      _of(planterId).add(
        DiaryEntry(
          id: 'e${_next++}',
          day: entry.day,
          category: entry.category,
          amount: entry.amount,
          crop: entry.crop,
          note: entry.note,
        ),
      );

  @override
  Future<void> delete(String id) async {
    for (final l in _byPlanter.values) {
      l.removeWhere((e) => e.id == id);
    }
  }
}

class SupabaseDiaryRepository implements DiaryRepository {
  SupabaseDiaryRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<DiaryEntry>> list(String planterId) async {
    final rows = await _db
        .from('diary_entries')
        .select()
        .eq('planter_id', planterId)
        .order('day', ascending: false)
        .limit(1000);
    return [for (final r in rows) DiaryEntry.fromRow(r)];
  }

  @override
  Future<void> add(String planterId, DiaryEntry e) =>
      _db.from('diary_entries').insert({
        'planter_id': planterId,
        'day': e.day.toIso8601String().substring(0, 10),
        'is_income': e.isIncome,
        'category': e.category.name,
        'amount': e.amount,
        'crop': e.crop?.name,
        'note': e.note,
      });

  @override
  Future<void> delete(String id) =>
      _db.from('diary_entries').delete().eq('id', id);
}
