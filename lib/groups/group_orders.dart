import 'package:supabase_flutter/supabase_flutter.dart';

import '../inputs/inputs_repository.dart';
import '../inputs/models.dart';
import '../services/auth_service.dart';

/// Neighbouring planters pool one product order to reach a bulk discount.
enum GroupStatus { open, placed, ready, cancelled }

class GroupMember {
  const GroupMember(this.planterId, this.name, this.quantity);
  final String planterId;
  final String name;
  final int quantity;
}

/// Platform discount tiers (units → percent). The store confirms the final
/// bill; tiers can later be set per store.
const groupTiers = <(int, double)>[(10, 5), (25, 8), (50, 10)];

double discountFor(int units) {
  var pct = 0.0;
  for (final (min, p) in groupTiers) {
    if (units >= min) pct = p;
  }
  return pct;
}

/// Units still needed for the next tier, or null at the top tier.
(int, double)? nextTier(int units) {
  for (final (min, p) in groupTiers) {
    if (units < min) return (min - units, p);
  }
  return null;
}

class GroupOrder {
  const GroupOrder({
    required this.id,
    required this.product,
    required this.creatorId,
    required this.creatorName,
    required this.deadline,
    required this.status,
    required this.members,
  });

  final String id;
  final StoreProduct product;
  final String creatorId;
  final String creatorName;
  final DateTime deadline;
  final GroupStatus status;
  final List<GroupMember> members;

  int get totalUnits => members.fold(0, (s, m) => s + m.quantity);
  double get discountPct => discountFor(totalUnits);
  double get unitPrice => product.price * (1 - discountPct / 100);
  int quantityOf(String planterId) => members
      .where((m) => m.planterId == planterId)
      .fold(0, (s, m) => s + m.quantity);

  GroupOrder copyWith({GroupStatus? status, List<GroupMember>? members}) =>
      GroupOrder(
        id: id,
        product: product,
        creatorId: creatorId,
        creatorName: creatorName,
        deadline: deadline,
        status: status ?? this.status,
        members: members ?? this.members,
      );
}

abstract class GroupOrderRepository {
  /// Open groups within [radiusKm], plus any group the planter is in.
  Future<List<GroupOrder>> near(
    String planterId,
    double lat,
    double lon, {
    double radiusKm = 25,
  });
  Future<GroupOrder> create(
    StoreProduct product,
    Profile creator,
    int quantity,
    DateTime deadline,
  );

  /// Sets the planter's quantity; 0 leaves the group.
  Future<void> join(String groupId, Profile planter, int quantity);
  Future<void> setStatus(String groupId, GroupStatus status);
  Future<List<GroupOrder>> forStore(String storeId);
}

class DemoGroupOrderRepository implements GroupOrderRepository {
  DemoGroupOrderRepository(this._inputs);
  final InputsRepository _inputs;
  final List<GroupOrder> _groups = [];
  bool _seeded = false;
  int _next = 1;

  Future<void> _seed(double lat, double lon) async {
    if (_seeded) return;
    _seeded = true;
    final offers = await _inputs.search('Potassium Phosphonate', lat, lon);
    if (offers.isEmpty) return;
    _groups.add(
      GroupOrder(
        id: 'g-seed',
        product: offers.first.product,
        creatorId: 'demo-thomas',
        creatorName: 'Thomas (Vandanmedu)',
        deadline: DateTime.now().add(const Duration(days: 3)),
        status: GroupStatus.open,
        members: const [
          GroupMember('demo-thomas', 'Thomas', 8),
          GroupMember('demo-mathew', 'Mathew', 6),
        ],
      ),
    );
  }

  int _index(String id) => _groups.indexWhere((g) => g.id == id);

  @override
  Future<List<GroupOrder>> near(
    String planterId,
    double lat,
    double lon, {
    double radiusKm = 25,
  }) async {
    await _seed(lat, lon);
    return [
      for (final g in _groups)
        if (g.quantityOf(planterId) > 0 ||
            g.creatorId == planterId ||
            (g.status == GroupStatus.open &&
                distanceKm(
                      lat,
                      lon,
                      g.product.store.lat,
                      g.product.store.lon,
                    ) <=
                    radiusKm))
          g,
    ];
  }

  @override
  Future<GroupOrder> create(
    StoreProduct product,
    Profile creator,
    int quantity,
    DateTime deadline,
  ) async {
    final g = GroupOrder(
      id: 'g${_next++}',
      product: product,
      creatorId: creator.id,
      creatorName: creator.name,
      deadline: deadline,
      status: GroupStatus.open,
      members: [GroupMember(creator.id, creator.name, quantity)],
    );
    _groups.add(g);
    return g;
  }

  @override
  Future<void> join(String groupId, Profile planter, int quantity) async {
    final i = _index(groupId);
    final g = _groups[i];
    _groups[i] = g.copyWith(
      members: [
        for (final m in g.members)
          if (m.planterId != planter.id) m,
        if (quantity > 0) GroupMember(planter.id, planter.name, quantity),
      ],
    );
  }

  @override
  Future<void> setStatus(String groupId, GroupStatus status) async {
    final i = _index(groupId);
    _groups[i] = _groups[i].copyWith(status: status);
  }

  @override
  Future<List<GroupOrder>> forStore(String storeId) async => [
    for (final g in _groups)
      if (g.product.store.id == storeId && g.status != GroupStatus.open) g,
  ];
}

/// Tables: group_orders, group_order_members (migration 0009).
class SupabaseGroupOrderRepository implements GroupOrderRepository {
  SupabaseGroupOrderRepository(this._db, this._inputs);
  final SupabaseClient _db;
  final SupabaseInputsRepository _inputs;

  static const _select =
      '*, store_products(*, stores(*), chemicals(*)), group_order_members(*)';

  GroupOrder _group(Map<String, dynamic> r) => GroupOrder(
    id: r['id'] as String,
    product: _inputs.productFromRow(
      r['store_products'] as Map<String, dynamic>,
    ),
    creatorId: r['creator_id'] as String,
    creatorName: (r['creator_name'] as String?) ?? '',
    deadline: DateTime.parse(r['deadline'] as String),
    status: GroupStatus.values.byName(r['status'] as String),
    members: [
      for (final m in (r['group_order_members'] as List? ?? const []))
        GroupMember(
          m['planter_id'] as String,
          (m['planter_name'] as String?) ?? '',
          m['quantity'] as int,
        ),
    ],
  );

  @override
  Future<List<GroupOrder>> near(
    String planterId,
    double lat,
    double lon, {
    double radiusKm = 25,
  }) async {
    final rows = await _db
        .from('group_orders')
        .select(_select)
        .inFilter('status', ['open', 'placed', 'ready'])
        .order('deadline');
    return [
      for (final g in rows.map(_group))
        if (g.quantityOf(planterId) > 0 ||
            g.creatorId == planterId ||
            (g.status == GroupStatus.open &&
                distanceKm(
                      lat,
                      lon,
                      g.product.store.lat,
                      g.product.store.lon,
                    ) <=
                    radiusKm))
          g,
    ];
  }

  @override
  Future<GroupOrder> create(
    StoreProduct product,
    Profile creator,
    int quantity,
    DateTime deadline,
  ) async {
    final row = await _db
        .from('group_orders')
        .insert({
          'product_id': product.id,
          'creator_id': creator.id,
          'creator_name': creator.name,
          'deadline': deadline.toUtc().toIso8601String(),
        })
        .select('id')
        .single();
    await join(row['id'] as String, creator, quantity);
    final full = await _db
        .from('group_orders')
        .select(_select)
        .eq('id', row['id'] as String)
        .single();
    return _group(full);
  }

  @override
  Future<void> join(String groupId, Profile planter, int quantity) async {
    if (quantity <= 0) {
      await _db
          .from('group_order_members')
          .delete()
          .eq('group_id', groupId)
          .eq('planter_id', planter.id);
      return;
    }
    await _db.from('group_order_members').upsert({
      'group_id': groupId,
      'planter_id': planter.id,
      'planter_name': planter.name,
      'quantity': quantity,
    });
  }

  @override
  Future<void> setStatus(String groupId, GroupStatus status) => _db
      .from('group_orders')
      .update({'status': status.name})
      .eq('id', groupId);

  @override
  Future<List<GroupOrder>> forStore(String storeId) async {
    final rows = await _db
        .from('group_orders')
        .select(
          '*, store_products!inner(*, stores(*), chemicals(*)), group_order_members(*)',
        )
        .eq('store_products.store_id', storeId)
        .inFilter('status', ['placed', 'ready'])
        .order('created_at', ascending: false);
    return rows.map(_group).toList();
  }
}
