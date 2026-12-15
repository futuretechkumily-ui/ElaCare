import 'dart:math';

class Chemical {
  const Chemical(this.id, this.name, this.category, {this.aliases = const []});
  final String id;
  final String name;
  final String category;
  final List<String> aliases;

  /// Case-insensitive match on the name or any alias, either way round,
  /// so "Bordeaux mixture 1%" finds Copper Sulphate.
  bool matches(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return true;
    for (final n in [name, ...aliases]) {
      final l = n.toLowerCase();
      if (l.contains(q) || q.contains(l)) return true;
    }
    return false;
  }
}

class Store {
  const Store({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.place,
    required this.lat,
    required this.lon,
    this.delivers = false,
    this.phone,
  });
  final String id;
  final String ownerId;

  /// Shop's business phone (10 digits), shown with Call / WhatsApp buttons.
  final String? phone;
  final String name;
  final String place;
  final double lat;
  final double lon;
  final bool delivers;
}

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.store,
    required this.chemical,
    required this.brand,
    required this.packSize,
    required this.price,
    required this.stock,
  });
  final String id;
  final Store store;
  final Chemical chemical;
  final String brand;
  final String packSize;
  final double price;
  final int stock;

  StoreProduct copyWith({double? price, int? stock}) => StoreProduct(
    id: id,
    store: store,
    chemical: chemical,
    brand: brand,
    packSize: packSize,
    price: price ?? this.price,
    stock: stock ?? this.stock,
  );
}

/// A product with its distance from the planter.
class ProductOffer {
  const ProductOffer(this.product, this.distanceKm);
  final StoreProduct product;
  final double distanceKm;
}

enum BookingMode { pickup, delivery }

enum BookingStatus { reserved, closed, cancelled }

class Booking {
  const Booking({
    required this.id,
    required this.product,
    required this.planterId,
    required this.planterName,
    required this.quantity,
    required this.mode,
    required this.status,
    required this.createdAt,
    this.billAmount,
    this.commissionPct = 3,
  });
  final String id;
  final StoreProduct product;
  final String planterId;
  final String planterName;
  final int quantity;
  final BookingMode mode;
  final BookingStatus status;
  final DateTime createdAt;
  final double? billAmount;
  final double commissionPct;

  double get estimate => product.price * quantity;
  double get commission => (billAmount ?? 0) * commissionPct / 100;

  Booking copyWith({BookingStatus? status, double? billAmount}) => Booking(
    id: id,
    product: product,
    planterId: planterId,
    planterName: planterName,
    quantity: quantity,
    mode: mode,
    status: status ?? this.status,
    createdAt: createdAt,
    billAmount: billAmount ?? this.billAmount,
    commissionPct: commissionPct,
  );
}

/// Great-circle distance in km.
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a =
      sin(dLat / 2) * sin(dLat / 2) +
      cos(rad(lat1)) * cos(rad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  return 2 * r * asin(sqrt(a));
}

enum OfferSort { cheapest, nearest }

/// Sorts offers; out-of-stock offers always go last.
List<ProductOffer> sortOffers(List<ProductOffer> offers, OfferSort by) {
  final list = List.of(offers);
  list.sort((a, b) {
    final stock = (a.product.stock > 0 ? 0 : 1).compareTo(
      b.product.stock > 0 ? 0 : 1,
    );
    if (stock != 0) return stock;
    return by == OfferSort.cheapest
        ? a.product.price.compareTo(b.product.price)
        : a.distanceKm.compareTo(b.distanceKm);
  });
  return list;
}
