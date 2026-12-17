import 'models.dart';

/// A date range, both ends inclusive (whole days).
class DayRange {
  DayRange(DateTime from, DateTime to) : from = dayOf(from), to = dayOf(to);
  factory DayRange.day(DateTime d) => DayRange(d, d);
  factory DayRange.month(DateTime d) =>
      DayRange(DateTime(d.year, d.month), DateTime(d.year, d.month + 1, 0));
  final DateTime from;
  final DateTime to;

  bool has(DateTime d) {
    final x = dayOf(d);
    return !x.isBefore(from) && !x.isAfter(to);
  }

  List<DateTime> get days => [
    for (var d = from; !d.isAfter(to); d = DateTime(d.year, d.month, d.day + 1))
      d,
  ];
}

/// One line of a planter's ledger. Debit = the planter owes more.
class LedgerLine {
  const LedgerLine({
    required this.date,
    required this.text,
    this.debit = 0,
    this.credit = 0,
    this.balance = 0,
  });
  final DateTime date;
  final String text;
  final double debit;
  final double credit;
  final double balance;
}

/// A report: title, column headers, rows of cells. Cells are text so the
/// same table can be shown on screen, shared on WhatsApp or saved as CSV.
class ReportTable {
  const ReportTable(this.id, this.columns, this.rows, {this.totals});
  final String id;
  final List<String> columns;
  final List<List<String>> rows;
  final List<String>? totals;

  String toCsv() {
    String cell(String s) =>
        s.contains(RegExp(r'[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
    return [
      columns.map(cell).join(','),
      for (final r in rows) r.map(cell).join(','),
      if (totals != null) totals!.map(cell).join(','),
    ].join('\n');
  }
}

String _n(double v, [int digits = 2]) {
  final s = v.toStringAsFixed(digits);
  return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
}

String _d(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

/// All of a unit's records, with the calculations the screens and reports
/// need. Built from what the repository returns.
class DryerBook {
  DryerBook({
    required this.dryer,
    this.planters = const [],
    this.receipts = const [],
    this.batches = const [],
    this.deliveries = const [],
    this.expenses = const [],
    this.charges = const [],
    this.payments = const [],
    this.days = const [],
    this.allocations = const [],
    this.slots = const [],
  });

  final Dryer dryer;
  final List<DryerPlanter> planters;
  final List<DryerReceipt> receipts;
  final List<DryerBatch> batches;
  final List<DryerDelivery> deliveries;
  final List<DryerExpense> expenses;
  final List<DryerCharge> charges;
  final List<DryerPayment> payments;
  final List<DryerDay> days;
  final List<DryerAllocation> allocations;
  final List<DryerSlot> slots;

  DryerPlanter? planter(String id) {
    for (final p in planters) {
      if (p.id == id) return p;
    }
    return null;
  }

  String planterName(String id) => planter(id)?.name ?? '?';

  DryerReceipt? receipt(String id) {
    for (final r in receipts) {
      if (r.id == id) return r;
    }
    return null;
  }

  DryerBatch? batch(String id) {
    for (final b in batches) {
      if (b.id == id) return b;
    }
    return null;
  }

  bool isClosed(DateTime day) => days.any((d) => dayOf(d.day) == dayOf(day));

  // Stock --------------------------------------------------------------

  /// Green kg of a receipt already put into batches.
  double batchedGreen(String receiptId) => kg3(
    batches
        .where((b) => b.receiptId == receiptId)
        .fold<double>(0, (a, b) => a + b.greenKg),
  );

  /// Green kg of a receipt not yet put into a batch.
  double unbatchedGreen(DryerReceipt r) => kg3(r.greenKg - batchedGreen(r.id));

  /// Dry kg of a batch already returned.
  double deliveredDry(String batchId) => kg3(
    deliveries
        .where((d) => d.batchId == batchId)
        .fold<double>(0, (a, d) => a + d.dryKg),
  );

  /// Dry kg of a batch still at the unit.
  double dryInHand(DryerBatch b) =>
      b.dryKg == null ? 0 : kg3(b.dryKg! - deliveredDry(b.id));

  /// Green kg not yet dried: unbatched plus batches without a dry weight.
  double pendingDrying({String? planterRef}) => kg3(
    receipts
            .where((r) => planterRef == null || r.planterRef == planterRef)
            .fold<double>(0, (a, r) => a + unbatchedGreen(r)) +
        batches
            .where(
              (b) =>
                  b.dryKg == null &&
                  (planterRef == null || b.planterRef == planterRef),
            )
            .fold<double>(0, (a, b) => a + b.greenKg),
  );

  /// Dry kg at the unit waiting to go back to planters.
  double dryStock({String? planterRef}) => kg3(
    batches
        .where((b) => planterRef == null || b.planterRef == planterRef)
        .fold<double>(0, (a, b) => a + dryInHand(b)),
  );

  /// (received, batched, remaining) green kg for a planter.
  (double, double, double) greenStock(String planterRef) {
    final mine = receipts.where((r) => r.planterRef == planterRef);
    final got = mine.fold<double>(0, (a, r) => a + r.greenKg);
    final used = mine.fold<double>(0, (a, r) => a + batchedGreen(r.id));
    return (kg3(got), kg3(used), kg3(got - used));
  }

  /// (produced, delivered, remaining) dry kg for a planter.
  (double, double, double) dryStockOf(String planterRef) {
    final mine = batches.where((b) => b.planterRef == planterRef);
    final made = mine.fold<double>(0, (a, b) => a + (b.dryKg ?? 0));
    final out = mine.fold<double>(0, (a, b) => a + deliveredDry(b.id));
    return (kg3(made), kg3(out), kg3(made - out));
  }

  /// Batches with dry cardamom still to return.
  List<DryerBatch> get pendingDeliveries => [
    for (final b in batches)
      if (dryInHand(b) > 0) b,
  ];

  // Money --------------------------------------------------------------

  double labourIn(DayRange r) => money(
    receipts
        .where((x) => r.has(x.receivedAt))
        .fold<double>(0, (a, x) => a + x.labour),
  );

  double chargesIn(DayRange r) => money(
    charges.where((x) => r.has(x.day)).fold<double>(0, (a, x) => a + x.amount),
  );

  double expensesIn(DayRange r, {String? category}) => money(
    expenses
        .where(
          (x) => r.has(x.day) && (category == null || x.category == category),
        )
        .fold<double>(0, (a, x) => a + x.amount),
  );

  double allocatedIn(DayRange r) => money(
    allocations
        .where((x) => r.has(x.day))
        .fold<double>(0, (a, x) => a + x.amount),
  );

  /// Business income: labour/service charge + other services
  /// (+ recovered expenses when the unit bills them).
  double incomeIn(DayRange r) => money(
    labourIn(r) + chargesIn(r) + (dryer.recoverExpenses ? allocatedIn(r) : 0),
  );

  double netIn(DayRange r) => money(incomeIn(r) - expensesIn(r));

  double cashIn(DayRange r) => money(
    payments
        .where((p) => r.has(p.paidOn))
        .fold<double>(0, (a, p) => a + p.amount),
  );

  double cashOut(DayRange r) => money(
    expenses
        .where((x) => r.has(x.day) && x.method != 'credit')
        .fold<double>(0, (a, x) => a + x.amount),
  );

  /// The planter's ledger, oldest first, with a running balance.
  List<LedgerLine> ledger(String planterRef, {String Function(String)? t}) {
    String tx(String k) => t?.call(k) ?? k;
    final p = planter(planterRef);
    final raw = <(DateTime, String, double, double)>[
      for (final r in receipts.where((r) => r.planterRef == planterRef))
        (
          r.receivedAt,
          '${tx('dry.labour')} #${r.no}: ${_n(r.greenKg, 3)} kg x ₹${_n(r.labourRate)}',
          r.labour,
          0,
        ),
      for (final c in charges.where((c) => c.planterRef == planterRef))
        (c.day, c.description, c.amount, 0),
      if (dryer.recoverExpenses)
        for (final a in allocations.where((a) => a.planterRef == planterRef))
          (a.day, '${tx('dry.allocShort')} ${_d(a.day)}', a.amount, 0),
      for (final pay in payments.where((x) => x.planterRef == planterRef))
        (
          pay.paidOn,
          '${tx('dry.payment')} (${pay.method})${pay.note == null ? '' : ' ${pay.note}'}',
          0,
          pay.amount,
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    var bal = p?.openingBalance ?? 0;
    final out = <LedgerLine>[
      LedgerLine(
        date: p?.createdAt ?? DateTime(2000),
        text: tx('dry.opening'),
        debit: bal > 0 ? bal : 0,
        credit: bal < 0 ? -bal : 0,
        balance: money(bal),
      ),
    ];
    for (final (d, text, dr, cr) in raw) {
      bal = money(bal + dr - cr);
      out.add(
        LedgerLine(date: d, text: text, debit: dr, credit: cr, balance: bal),
      );
    }
    return out;
  }

  double balance(String planterRef) {
    final l = ledger(planterRef);
    return l.isEmpty ? 0 : l.last.balance;
  }

  // Expense allocation ---------------------------------------------------

  /// Basis per planter for [day]: batches drying that day (green kg, dry kg
  /// or machine hours); if none, green kg received that day.
  Map<String, double> basisFor(DateTime day, AllocationMethod m) {
    final out = <String, double>{};
    for (final b in batches.where((b) => b.activeOn(day))) {
      final v = switch (m) {
        AllocationMethod.dryKg => b.dryKg ?? b.expected,
        AllocationMethod.machineHours => b.machineHours ?? 0,
        _ => b.greenKg,
      };
      out[b.planterRef] = (out[b.planterRef] ?? 0) + v;
    }
    out.removeWhere((_, v) => v <= 0);
    if (out.isEmpty) {
      for (final r in receipts.where(
        (r) => dayOf(r.receivedAt) == dayOf(day),
      )) {
        out[r.planterRef] = (out[r.planterRef] ?? 0) + r.greenKg;
      }
    }
    return out;
  }

  // Dashboard ------------------------------------------------------------

  double receivedIn(DayRange r) => kg3(
    receipts
        .where((x) => r.has(x.receivedAt))
        .fold<double>(0, (a, x) => a + x.greenKg),
  );

  /// Green kg that started drying in the range (each batch once).
  double processedIn(DayRange r) => kg3(
    batches
        .where((b) => b.startedOn != null && r.has(b.startedOn!))
        .fold<double>(0, (a, b) => a + b.greenKg),
  );

  /// Dry kg of batches finished in the range.
  double producedIn(DayRange r) => kg3(
    batches
        .where(
          (b) =>
              b.dryKg != null && b.completedOn != null && r.has(b.completedOn!),
        )
        .fold<double>(0, (a, b) => a + b.dryKg!),
  );

  /// Green kg of the batches finished in the range (for yield).
  double finishedGreenIn(DayRange r) => kg3(
    batches
        .where(
          (b) =>
              b.dryKg != null && b.completedOn != null && r.has(b.completedOn!),
        )
        .fold<double>(0, (a, b) => a + b.greenKg),
  );

  // Reports --------------------------------------------------------------

  static const reportIds = [
    'receiving',
    'planterReceiving',
    'batches',
    'ratio',
    'dailyProduction',
    'monthlyProduction',
    'labour',
    'expenses',
    'allocation',
    'ledger',
    'stock',
    'pendingDelivery',
    'outstanding',
    'pnl',
    'performance',
  ];

  ReportTable report(
    String id,
    DayRange r, {
    String? planterRef,
    required String Function(String) t,
  }) {
    final inRange = receipts.where((x) => r.has(x.receivedAt)).toList()
      ..sort((a, b) => a.no.compareTo(b.no));
    switch (id) {
      case 'receiving':
        return ReportTable(
          id,
          [
            t('dry.receiptNo'),
            t('dry.date'),
            t('dry.planter'),
            t('dry.greenKg'),
            t('dry.bags'),
            t('dry.quality'),
            t('dry.moisture'),
            t('dry.labour'),
          ],
          [
            for (final x in inRange)
              [
                '${x.no}',
                _d(x.receivedAt),
                planterName(x.planterRef),
                _n(x.greenKg, 3),
                '${x.bags}',
                x.quality ?? '',
                x.moisture == null ? '' : _n(x.moisture!),
                _n(x.labour),
              ],
          ],
          totals: [
            t('dry.total'),
            '',
            '',
            _n(inRange.fold<double>(0, (a, x) => a + x.greenKg), 3),
            '${inRange.fold<int>(0, (a, x) => a + x.bags)}',
            '',
            '',
            _n(inRange.fold<double>(0, (a, x) => a + x.labour)),
          ],
        );
      case 'planterReceiving':
        final by = <String, (double, double, int)>{};
        for (final x in inRange) {
          final v = by[x.planterRef] ?? (0, 0, 0);
          by[x.planterRef] = (v.$1 + x.greenKg, v.$2 + x.labour, v.$3 + 1);
        }
        return ReportTable(
          id,
          [
            t('dry.planter'),
            t('dry.receipts'),
            t('dry.greenKg'),
            t('dry.labour'),
          ],
          [
            for (final e in by.entries)
              [
                planterName(e.key),
                '${e.value.$3}',
                _n(e.value.$1, 3),
                _n(e.value.$2),
              ],
          ],
        );
      case 'batches':
      case 'ratio':
        final list =
            batches.where((b) => r.has(b.startedOn ?? b.createdAt)).toList()
              ..sort((a, b) => a.no.compareTo(b.no));
        if (id == 'ratio') {
          final by = <double, (double, double, double, int)>{};
          for (final b in list.where((b) => b.dryKg != null)) {
            final v = by[b.ratio] ?? (0, 0, 0, 0);
            by[b.ratio] = (
              v.$1 + b.greenKg,
              v.$2 + b.expected,
              v.$3 + b.dryKg!,
              v.$4 + 1,
            );
          }
          return ReportTable(
            id,
            [
              t('dry.ratio'),
              t('dry.batchesN'),
              t('dry.greenKg'),
              t('dry.expectedDry'),
              t('dry.actualDry'),
              t('dry.yield'),
              t('dry.difference'),
            ],
            [
              for (final e in by.entries)
                [
                  ratioLabel(e.key),
                  '${e.value.$4}',
                  _n(e.value.$1, 3),
                  _n(e.value.$2, 3),
                  _n(e.value.$3, 3),
                  '${_n(yieldPct(e.value.$1, e.value.$3))}%',
                  _n(e.value.$3 - e.value.$2, 3),
                ],
            ],
          );
        }
        return ReportTable(
          id,
          [
            t('dry.batchNo'),
            t('dry.planter'),
            t('dry.receiptNo'),
            t('dry.greenKg'),
            t('dry.ratio'),
            t('dry.expectedDry'),
            t('dry.actualDry'),
            t('dry.yield'),
            t('dry.loss'),
            t('dry.status'),
          ],
          [
            for (final b in list)
              [
                '${b.no}',
                planterName(b.planterRef),
                '${receipt(b.receiptId)?.no ?? ''}',
                _n(b.greenKg, 3),
                ratioLabel(b.ratio),
                _n(b.expected, 3),
                b.dryKg == null ? '' : _n(b.dryKg!, 3),
                b.yieldPercent == null ? '' : '${_n(b.yieldPercent!)}%',
                b.loss == null ? '' : _n(b.loss!, 3),
                t('dry.status.${b.status.name}'),
              ],
          ],
        );
      case 'dailyProduction':
        return ReportTable(
          id,
          [
            t('dry.date'),
            t('dry.received'),
            t('dry.processed'),
            t('dry.produced'),
            t('dry.yield'),
          ],
          [
            for (final d in r.days)
              if (receivedIn(DayRange.day(d)) > 0 ||
                  processedIn(DayRange.day(d)) > 0 ||
                  producedIn(DayRange.day(d)) > 0)
                [
                  _d(d),
                  _n(receivedIn(DayRange.day(d)), 3),
                  _n(processedIn(DayRange.day(d)), 3),
                  _n(producedIn(DayRange.day(d)), 3),
                  finishedGreenIn(DayRange.day(d)) == 0
                      ? ''
                      : '${_n(yieldPct(finishedGreenIn(DayRange.day(d)), producedIn(DayRange.day(d))))}%',
                ],
          ],
          totals: [
            t('dry.total'),
            _n(receivedIn(r), 3),
            _n(processedIn(r), 3),
            _n(producedIn(r), 3),
            '',
          ],
        );
      case 'monthlyProduction':
      case 'performance':
        final months = <DateTime>{
          for (final d in r.days) DateTime(d.year, d.month),
        }.toList();
        return ReportTable(
          id,
          id == 'monthlyProduction'
              ? [
                  t('dry.month'),
                  t('dry.received'),
                  t('dry.processed'),
                  t('dry.produced'),
                  t('dry.yield'),
                ]
              : [
                  t('dry.month'),
                  t('dry.received'),
                  t('dry.produced'),
                  t('dry.income'),
                  t('dry.expenses'),
                  t('dry.net'),
                  t('dry.cashIn'),
                ],
          [
            for (final m in months)
              () {
                final mr = DayRange.month(m);
                final label = '${m.month.toString().padLeft(2, '0')}-${m.year}';
                return id == 'monthlyProduction'
                    ? [
                        label,
                        _n(receivedIn(mr), 3),
                        _n(processedIn(mr), 3),
                        _n(producedIn(mr), 3),
                        finishedGreenIn(mr) == 0
                            ? ''
                            : '${_n(yieldPct(finishedGreenIn(mr), producedIn(mr)))}%',
                      ]
                    : [
                        label,
                        _n(receivedIn(mr), 3),
                        _n(producedIn(mr), 3),
                        _n(incomeIn(mr)),
                        _n(expensesIn(mr)),
                        _n(netIn(mr)),
                        _n(cashIn(mr)),
                      ];
              }(),
          ],
        );
      case 'labour':
        return ReportTable(
          id,
          [
            t('dry.date'),
            t('dry.greenKg'),
            t('dry.rate'),
            t('dry.labour'),
            t('dry.wages'),
          ],
          [
            for (final d in r.days)
              if (receivedIn(DayRange.day(d)) > 0 ||
                  expensesIn(DayRange.day(d), category: 'wages') > 0)
                [
                  _d(d),
                  _n(receivedIn(DayRange.day(d)), 3),
                  {
                    for (final x in receipts.where(
                      (x) => dayOf(x.receivedAt) == d,
                    ))
                      _n(x.labourRate),
                  }.join('/'),
                  _n(labourIn(DayRange.day(d))),
                  _n(expensesIn(DayRange.day(d), category: 'wages')),
                ],
          ],
          totals: [
            t('dry.total'),
            _n(receivedIn(r), 3),
            '',
            _n(labourIn(r)),
            _n(expensesIn(r, category: 'wages')),
          ],
        );
      case 'expenses':
        final list = expenses.where((x) => r.has(x.day)).toList()
          ..sort((a, b) => a.day.compareTo(b.day));
        return ReportTable(
          id,
          [
            t('dry.date'),
            t('dry.category'),
            t('dry.note'),
            t('dry.method'),
            t('dry.amount'),
          ],
          [
            for (final x in list)
              [
                _d(x.day),
                t('dry.cat.${x.category}'),
                x.description ?? '',
                t('dry.pay.${x.method}'),
                _n(x.amount),
              ],
          ],
          totals: [t('dry.total'), '', '', '', _n(expensesIn(r))],
        );
      case 'allocation':
        final list = allocations.where((x) => r.has(x.day)).toList()
          ..sort((a, b) => a.day.compareTo(b.day));
        return ReportTable(
          id,
          [
            t('dry.date'),
            t('dry.planter'),
            t('dry.basis'),
            t('dry.share'),
            t('dry.amount'),
          ],
          [
            for (final a in list)
              [
                _d(a.day),
                planterName(a.planterRef),
                _n(a.basis, 3),
                '${_n(a.sharePct)}%',
                _n(a.amount),
              ],
          ],
          totals: [t('dry.total'), '', '', '', _n(allocatedIn(r))],
        );
      case 'ledger':
        final refs = planterRef == null
            ? [for (final p in planters) p.id]
            : [planterRef];
        return ReportTable(
          id,
          [
            t('dry.planter'),
            t('dry.date'),
            t('dry.particulars'),
            t('dry.debit'),
            t('dry.credit'),
            t('dry.balance'),
          ],
          [
            for (final ref in refs)
              for (final l in ledger(ref, t: t))
                [
                  planterName(ref),
                  _d(l.date),
                  l.text,
                  l.debit == 0 ? '' : _n(l.debit),
                  l.credit == 0 ? '' : _n(l.credit),
                  _n(l.balance),
                ],
          ],
        );
      case 'stock':
        return ReportTable(
          id,
          [
            t('dry.planter'),
            t('dry.greenIn'),
            t('dry.greenBatched'),
            t('dry.greenLeft'),
            t('dry.dryMade'),
            t('dry.dryOut'),
            t('dry.dryLeft'),
          ],
          [
            for (final p in planters)
              () {
                final g = greenStock(p.id);
                final d = dryStockOf(p.id);
                return [
                  p.name,
                  _n(g.$1, 3),
                  _n(g.$2, 3),
                  _n(g.$3, 3),
                  _n(d.$1, 3),
                  _n(d.$2, 3),
                  _n(d.$3, 3),
                ];
              }(),
          ],
        );
      case 'pendingDelivery':
        return ReportTable(
          id,
          [
            t('dry.batchNo'),
            t('dry.planter'),
            t('dry.actualDry'),
            t('dry.dryOut'),
            t('dry.dryLeft'),
          ],
          [
            for (final b in pendingDeliveries)
              [
                '${b.no}',
                planterName(b.planterRef),
                _n(b.dryKg ?? 0, 3),
                _n(deliveredDry(b.id), 3),
                _n(dryInHand(b), 3),
              ],
          ],
        );
      case 'outstanding':
        final rows = [
          for (final p in planters)
            if (balance(p.id) != 0) [p.name, p.phone ?? '', _n(balance(p.id))],
        ];
        return ReportTable(
          id,
          [t('dry.planter'), t('dry.phone'), t('dry.balance')],
          rows,
          totals: [
            t('dry.total'),
            '',
            _n(planters.fold<double>(0, (a, p) => a + balance(p.id))),
          ],
        );
      case 'pnl':
      default:
        return ReportTable(
          'pnl',
          [t('dry.particulars'), t('dry.amount')],
          [
            [t('dry.labourIncome'), _n(labourIn(r))],
            [t('dry.otherIncome'), _n(chargesIn(r))],
            if (dryer.recoverExpenses) [t('dry.recovered'), _n(allocatedIn(r))],
            [t('dry.income'), _n(incomeIn(r))],
            for (final c in expenseCategories)
              if (expensesIn(r, category: c) > 0)
                ['  ${t('dry.cat.$c')}', _n(expensesIn(r, category: c))],
            [t('dry.expenses'), _n(expensesIn(r))],
            [t('dry.net'), _n(netIn(r))],
            [t('dry.cashIn'), _n(cashIn(r))],
            [t('dry.cashOut'), _n(cashOut(r))],
            [
              t('dry.receivable'),
              _n(planters.fold<double>(0, (a, p) => a + balance(p.id))),
            ],
          ],
        );
    }
  }
}
