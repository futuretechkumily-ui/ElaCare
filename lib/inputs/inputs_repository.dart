import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import 'models.dart';

/// Chemical search, store catalog and bookings.
abstract class InputsRepository {
  Future<List<Chemical>> chemicals();

  /// Products whose chemical matches [query], with distance from (lat, lon).
  Future<List<ProductOffer>> search(String query, double lat, double lon);

  Future<Booking> book(
    StoreProduct product,
    int quantity,
    BookingMode mode,
    Profile planter,
  );
  Future<List<Booking>> myBookings(String planterId);

  // Store owner
  Future<Store?> myStore(String ownerId);
  Future<Store> saveStore(Store store);
  Future<List<StoreProduct>> storeProducts(String storeId);
  Future<void> saveProduct({
    String? id,
    required Store store,
    required Chemical chemical,
    required String brand,
    required String packSize,
    required double price,
    required int stock,
  });
  Future<List<Booking>> storeBookings(String storeId);
  Future<void> closeBooking(Booking b, double billAmount);
  Future<void> cancelBooking(Booking b);
}

const demoChemicals = <Chemical>[
  Chemical('c1', 'Copper Oxychloride 50% WP', 'fungicide', aliases: ['COC']),
  Chemical(
    'c2',
    'Copper Sulphate',
    'fungicide',
    aliases: ['Bordeaux mixture', 'Bordeaux mixture 1%'],
  ),
  Chemical(
    'c3',
    'Potassium Phosphonate',
    'fungicide',
    aliases: ['Phosphonic acid'],
  ),
  Chemical('c4', 'Mancozeb 75% WP', 'fungicide'),
  Chemical('c5', 'Carbendazim 12% + Mancozeb 63% WP', 'fungicide'),
  Chemical(
    'c6',
    'Trichoderma (bio-fungicide)',
    'bio',
    aliases: ['Trichoderma'],
  ),
  Chemical('c7', 'Pseudomonas fluorescens', 'bio', aliases: ['Pseudomonas']),
  Chemical('c8', 'Neem oil 0.03%', 'bio', aliases: ['Neem']),
  Chemical(
    'c9',
    'Dolomite / agricultural lime',
    'lime',
    aliases: ['Lime', 'Dolomite'],
  ),
  Chemical('c10', 'Urea 46% N', 'fertilizer', aliases: ['Urea']),
  Chemical('c11', 'Rock phosphate', 'fertilizer', aliases: ['Rajphos']),
  Chemical(
    'c12',
    'Muriate of Potash (MOP)',
    'fertilizer',
    aliases: ['MOP', 'Potash'],
  ),
  Chemical('c13', 'NPK 18:18:18', 'fertilizer'),
  // Insecticides from the expert's stem borer notes (farm guide).
  Chemical(
    'c14',
    'Chlorantraniliprole 18.5% SC',
    'insecticide',
    aliases: ['Chlorantraniliprole'],
  ),
  Chemical(
    'c15',
    'Imidacloprid 70% WG',
    'insecticide',
    aliases: ['Imidacloprid'],
  ),
  Chemical(
    'c16',
    'Thiamethoxam 25% WG',
    'insecticide',
    aliases: ['Thiamethoxam'],
  ),
  Chemical(
    'c17',
    'Acetamiprid 20% SP',
    'insecticide',
    aliases: ['Acetamiprid'],
  ),
  Chemical(
    'c18',
    'Cyclaniliprole 10%',
    'insecticide',
    aliases: ['Cyclaniliprole'],
  ),
  Chemical('c19', 'Fipronil 5% SC', 'insecticide', aliases: ['Fipronil']),
  Chemical(
    'c20',
    'Lambda-cyhalothrin 5% EC',
    'insecticide',
    aliases: ['Lambda-cyhalothrin'],
  ),
  Chemical('c21', 'Pyriproxyfen', 'insecticide'),
  Chemical('c22', 'Bifenthrin', 'insecticide'),
  Chemical('c23', 'Cyantraniliprole', 'insecticide'),
  // Spices Board Plant Protection Code for Small Cardamom (2020).
  Chemical(
    'c24',
    'Fosetyl-Aluminium 80% WP',
    'fungicide',
    aliases: ['Fosetyl'],
  ),
  Chemical(
    'c25',
    'Diafenthiuron 50% WP',
    'insecticide',
    aliases: ['Diafenthiuron'],
  ),
  Chemical('c26', 'Quinalphos 25% EC', 'insecticide', aliases: ['Quinalphos']),
  Chemical('c27', 'Beauveria bassiana', 'bio', aliases: ['Beauveria']),
  Chemical('c28', 'Metarhizium anisopliae', 'bio', aliases: ['Metarhizium']),
  Chemical('c29', 'Neem cake', 'fertilizer'),
  Chemical(
    'c30',
    'Muriate of potash (MOP)',
    'fertilizer',
    aliases: ['MOP', 'Potash'],
  ),
  Chemical(
    'c31',
    'Potassium nitrate 13:0:45',
    'fertilizer',
    aliases: ['13:0:45'],
  ),
  Chemical(
    'c32',
    'Imidacloprid 17.8% SL',
    'insecticide',
    aliases: ['Imidacloprid'],
  ),
  Chemical(
    'c33',
    'Thiamethoxam 30% FS',
    'insecticide',
    aliases: ['Thiamethoxam'],
  ),
  Chemical(
    'c34',
    'Emamectin benzoate 5%',
    'insecticide',
    aliases: ['Emamectin'],
  ),
  Chemical(
    'c35',
    'Fipronil 15% + Chlorantraniliprole',
    'insecticide',
    aliases: ['Fipronil'],
  ),
  // Full catalog for the product picker (migration 0025).
  Chemical(
    'c36',
    "Hexaconazole 5% SC",
    'fungicide',
    aliases: ["Hexaconazole", "Contaf"],
  ),
  Chemical(
    'c37',
    "Propiconazole 25% EC",
    'fungicide',
    aliases: ["Propiconazole", "Tilt"],
  ),
  Chemical(
    'c38',
    "Tebuconazole 25.9% EC",
    'fungicide',
    aliases: ["Tebuconazole", "Folicur"],
  ),
  Chemical(
    'c39',
    "Difenoconazole 25% EC",
    'fungicide',
    aliases: ["Difenoconazole", "Score"],
  ),
  Chemical(
    'c40',
    "Azoxystrobin 23% SC",
    'fungicide',
    aliases: ["Azoxystrobin", "Amistar"],
  ),
  Chemical(
    'c41',
    "Azoxystrobin 11% + Tebuconazole 18.3% SC",
    'fungicide',
    aliases: ["Custodia"],
  ),
  Chemical(
    'c42',
    "Trifloxystrobin 25% + Tebuconazole 50% WG",
    'fungicide',
    aliases: ["Nativo"],
  ),
  Chemical(
    'c43',
    "Metalaxyl 8% + Mancozeb 64% WP",
    'fungicide',
    aliases: ["Metalaxyl", "Ridomil"],
  ),
  Chemical(
    'c44',
    "Metalaxyl-M 4% + Mancozeb 64% WP",
    'fungicide',
    aliases: ["Metalaxyl-M"],
  ),
  Chemical(
    'c45',
    "Cymoxanil 8% + Mancozeb 64% WP",
    'fungicide',
    aliases: ["Cymoxanil", "Curzate"],
  ),
  Chemical(
    'c46',
    "Dimethomorph 50% WP",
    'fungicide',
    aliases: ["Dimethomorph", "Acrobat"],
  ),
  Chemical(
    'c47',
    "Mandipropamid 23.4% SC",
    'fungicide',
    aliases: ["Mandipropamid", "Revus"],
  ),
  Chemical(
    'c48',
    "Copper hydroxide 77% WP",
    'fungicide',
    aliases: ["Copper hydroxide", "Kocide"],
  ),
  Chemical(
    'c49',
    "Carbendazim 50% WP",
    'fungicide',
    aliases: ["Carbendazim", "Bavistin"],
  ),
  Chemical(
    'c50',
    "Thiophanate-methyl 70% WP",
    'fungicide',
    aliases: ["Thiophanate", "Roko"],
  ),
  Chemical(
    'c51',
    "Propineb 70% WP",
    'fungicide',
    aliases: ["Propineb", "Antracol"],
  ),
  Chemical('c52', "Captan 50% WP", 'fungicide', aliases: ["Captan"]),
  Chemical('c53', "Zineb 75% WP", 'fungicide', aliases: ["Zineb"]),
  Chemical(
    'c54',
    "Wettable sulphur 80% WG",
    'fungicide',
    aliases: ["Sulphur", "Sulfex"],
  ),
  Chemical('c55', "Validamycin 3% L", 'fungicide', aliases: ["Validamycin"]),
  Chemical(
    'c56',
    "Kasugamycin 3% SL",
    'fungicide',
    aliases: ["Kasugamycin", "Kasu-B"],
  ),
  Chemical(
    'c57',
    "Streptomycin sulphate + Tetracycline 90:10 SP",
    'fungicide',
    aliases: ["Streptocycline", "Plantomycin"],
  ),
  Chemical(
    'c58',
    "Spinosad 45% SC",
    'insecticide',
    aliases: ["Spinosad", "Tracer"],
  ),
  Chemical(
    'c59',
    "Spinetoram 11.7% SC",
    'insecticide',
    aliases: ["Spinetoram", "Delegate"],
  ),
  Chemical(
    'c60',
    "Flubendiamide 39.35% SC",
    'insecticide',
    aliases: ["Flubendiamide", "Fame"],
  ),
  Chemical(
    'c61',
    "Chlorantraniliprole 0.4% GR",
    'insecticide',
    aliases: ["Ferterra"],
  ),
  Chemical(
    'c62',
    "Thiacloprid 21.7% SC",
    'insecticide',
    aliases: ["Thiacloprid", "Alanto"],
  ),
  Chemical(
    'c63',
    "Dinotefuran 20% SG",
    'insecticide',
    aliases: ["Dinotefuran", "Token"],
  ),
  Chemical(
    'c64',
    "Clothianidin 50% WDG",
    'insecticide',
    aliases: ["Clothianidin", "Dantotsu"],
  ),
  Chemical(
    'c65',
    "Flonicamid 50% WG",
    'insecticide',
    aliases: ["Flonicamid", "Ulala"],
  ),
  Chemical(
    'c66',
    "Sulfoxaflor 21.8% SC",
    'insecticide',
    aliases: ["Sulfoxaflor"],
  ),
  Chemical(
    'c67',
    "Buprofezin 25% SC",
    'insecticide',
    aliases: ["Buprofezin", "Applaud"],
  ),
  Chemical('c68', "Profenofos 50% EC", 'insecticide', aliases: ["Profenofos"]),
  Chemical(
    'c69',
    "Dimethoate 30% EC",
    'insecticide',
    aliases: ["Dimethoate", "Rogor"],
  ),
  Chemical('c70', "Malathion 50% EC", 'insecticide', aliases: ["Malathion"]),
  Chemical(
    'c71',
    "Cypermethrin 10% EC",
    'insecticide',
    aliases: ["Cypermethrin"],
  ),
  Chemical(
    'c72',
    "Deltamethrin 2.8% EC",
    'insecticide',
    aliases: ["Deltamethrin", "Decis"],
  ),
  Chemical(
    'c73',
    "Novaluron 10% EC",
    'insecticide',
    aliases: ["Novaluron", "Rimon"],
  ),
  Chemical(
    'c74',
    "Tolfenpyrad 15% EC",
    'insecticide',
    aliases: ["Tolfenpyrad", "Keefun"],
  ),
  Chemical(
    'c75',
    "Cartap hydrochloride 4% G",
    'insecticide',
    aliases: ["Cartap", "Padan"],
  ),
  Chemical(
    'c76',
    "Abamectin 1.9% EC",
    'acaricide',
    aliases: ["Abamectin", "Vertimec"],
  ),
  Chemical(
    'c77',
    "Propargite 57% EC",
    'acaricide',
    aliases: ["Propargite", "Omite"],
  ),
  Chemical(
    'c78',
    "Fenpyroximate 5% EC",
    'acaricide',
    aliases: ["Fenpyroximate", "Mitigate"],
  ),
  Chemical(
    'c79',
    "Spiromesifen 22.9% SC",
    'acaricide',
    aliases: ["Spiromesifen", "Oberon"],
  ),
  Chemical(
    'c80',
    "Hexythiazox 5.45% EC",
    'acaricide',
    aliases: ["Hexythiazox", "Maiden"],
  ),
  Chemical(
    'c81',
    "Fenazaquin 10% EC",
    'acaricide',
    aliases: ["Fenazaquin", "Magister"],
  ),
  Chemical(
    'c82',
    "Fluopyram 34.48% SC",
    'nematicide',
    aliases: ["Fluopyram", "Velum"],
  ),
  Chemical(
    'c83',
    "Fluensulfone 2% GR",
    'nematicide',
    aliases: ["Fluensulfone", "Nimitz"],
  ),
  Chemical(
    'c84',
    "Glyphosate 41% SL",
    'herbicide',
    aliases: ["Glyphosate", "Roundup"],
  ),
  Chemical(
    'c85',
    "Glufosinate ammonium 13.5% SL",
    'herbicide',
    aliases: ["Glufosinate", "Basta"],
  ),
  Chemical('c86', "Bacillus subtilis", 'bio', aliases: ["Bacillus"]),
  Chemical(
    'c87',
    "Purpureocillium (Paecilomyces) lilacinum",
    'bio',
    aliases: ["Paecilomyces", "Lilacinus"],
  ),
  Chemical(
    'c88',
    "Lecanicillium (Verticillium) lecanii",
    'bio',
    aliases: ["Verticillium", "Lecanii"],
  ),
  Chemical('c89', "Pochonia chlamydosporia", 'bio', aliases: ["Pochonia"]),
  Chemical('c90', "Bacillus thuringiensis (Bt)", 'bio', aliases: ["Bt"]),
  Chemical(
    'c91',
    "Azadirachtin 1500 ppm (neem)",
    'bio',
    aliases: ["Azadirachtin"],
  ),
  Chemical('c92', "PGPR Mix-I", 'biofertilizer', aliases: ["PGPR"]),
  Chemical('c93', "Azospirillum", 'biofertilizer'),
  Chemical(
    'c94',
    "Phosphate solubilising bacteria (PSB)",
    'biofertilizer',
    aliases: ["PSB", "Phosphobacteria"],
  ),
  Chemical(
    'c95',
    "Potash mobilising bacteria (KMB)",
    'biofertilizer',
    aliases: ["KMB"],
  ),
  Chemical(
    'c96',
    "Arbuscular mycorrhiza (VAM)",
    'biofertilizer',
    aliases: ["VAM", "Mycorrhiza"],
  ),
  Chemical(
    'c97',
    "DAP 18:46:0",
    'fertilizer',
    aliases: ["DAP", "Diammonium phosphate"],
  ),
  Chemical(
    'c98',
    "Single super phosphate (SSP)",
    'fertilizer',
    aliases: ["SSP", "Super phosphate"],
  ),
  Chemical(
    'c99',
    "Ammonium sulphate 20.6% N",
    'fertilizer',
    aliases: ["Ammonium sulphate"],
  ),
  Chemical(
    'c100',
    "Factamphos 20:20:0:13",
    'fertilizer',
    aliases: ["Factamphos"],
  ),
  Chemical('c101', "NPK 10:26:26", 'fertilizer', aliases: ["10:26:26"]),
  Chemical('c102', "NPK 15:15:15", 'fertilizer', aliases: ["15:15:15"]),
  Chemical('c103', "NPK 17:17:17", 'fertilizer', aliases: ["17:17:17"]),
  Chemical(
    'c104',
    "NPK 19:19:19 (water soluble)",
    'fertilizer',
    aliases: ["19:19:19"],
  ),
  Chemical(
    'c105',
    "NPK 20:20:20 (water soluble)",
    'fertilizer',
    aliases: ["20:20:20"],
  ),
  Chemical(
    'c106',
    "NPK 13:40:13 (water soluble)",
    'fertilizer',
    aliases: ["13:40:13"],
  ),
  Chemical(
    'c107',
    "Mono ammonium phosphate 12:61:0",
    'fertilizer',
    aliases: ["MAP", "12:61:0"],
  ),
  Chemical(
    'c108',
    "Mono potassium phosphate 0:52:34",
    'fertilizer',
    aliases: ["MKP", "0:52:34"],
  ),
  Chemical(
    'c109',
    "Sulphate of potash 0:0:50 (SOP)",
    'fertilizer',
    aliases: ["SOP", "Potassium sulphate"],
  ),
  Chemical(
    'c110',
    "Urea phosphate 17:44:0",
    'fertilizer',
    aliases: ["Urea phosphate"],
  ),
  Chemical(
    'c111',
    "Calcium nitrate",
    'fertilizer',
    aliases: ["Calcium nitrate"],
  ),
  Chemical(
    'c112',
    "Magnesium sulphate",
    'nutrient',
    aliases: ["MgSO4", "Magnesium"],
  ),
  Chemical(
    'c113',
    "Gypsum (calcium sulphate)",
    'nutrient',
    aliases: ["Gypsum", "Calcium"],
  ),
  Chemical(
    'c114',
    "Sulphur 90% granules",
    'nutrient',
    aliases: ["Bentonite sulphur"],
  ),
  Chemical('c115', "Zinc sulphate 21%", 'nutrient', aliases: ["Zinc", "ZnSO4"]),
  Chemical('c116', "Chelated zinc EDTA 12%", 'nutrient', aliases: ["Zn EDTA"]),
  Chemical('c117', "Borax 10.5% B", 'nutrient', aliases: ["Borax", "Boron"]),
  Chemical(
    'c118',
    "Solubor (disodium octaborate) 20% B",
    'nutrient',
    aliases: ["Solubor", "Boron 20%"],
  ),
  Chemical('c119', "Ferrous sulphate", 'nutrient', aliases: ["Iron", "FeSO4"]),
  Chemical('c120', "Manganese sulphate", 'nutrient', aliases: ["Manganese"]),
  Chemical('c121', "Sodium molybdate", 'nutrient', aliases: ["Molybdenum"]),
  Chemical(
    'c122',
    "Micronutrient mixture (cardamom)",
    'nutrient',
    aliases: ["Micronutrient", "Multiplex", "Micro mix"],
  ),
  Chemical('c123', "Vermicompost", 'organic'),
  Chemical(
    'c124',
    "Farmyard manure (FYM)",
    'organic',
    aliases: ["FYM", "Cow dung"],
  ),
  Chemical('c125', "Poultry manure", 'organic', aliases: ["Kozhi vallam"]),
  Chemical('c126', "Bone meal", 'organic', aliases: ["Bone meal"]),
  Chemical('c127', "Groundnut cake", 'organic', aliases: ["Kadala pinnakku"]),
  Chemical('c128', "Seaweed extract", 'organic', aliases: ["Seaweed"]),
  Chemical('c129', "Humic acid", 'organic', aliases: ["Humic"]),
  Chemical(
    'c130',
    "Quick lime (calcium oxide)",
    'lime',
    aliases: ["Quick lime", "Neetu kakka"],
  ),
  Chemical(
    'c131',
    "Sticker / spreader (adjuvant)",
    'adjuvant',
    aliases: ["Sticker", "Spreader", "Silicone"],
  ),
];

/// In-memory catalog with three sample stores.
class DemoInputsRepository implements InputsRepository {
  DemoInputsRepository({bool seed = true}) {
    if (seed) _seed();
  }

  final List<Store> _stores = [];
  final List<StoreProduct> _products = [];
  final List<Booking> _bookings = [];
  int _next = 1;
  String _id(String p) => '$p${_next++}';

  Chemical _chem(String id) => demoChemicals.firstWhere((c) => c.id == id);

  void _seed() {
    const a = Store(
      id: 's1',
      ownerId: 'demo-a',
      name: 'Vandanmedu Krishi Store',
      place: 'Vandanmedu',
      lat: 9.704,
      lon: 77.155,
      phone: '9000000201',
    );
    const b = Store(
      id: 's2',
      ownerId: 'demo-b',
      name: 'Kumily Agro Centre',
      place: 'Kumily',
      lat: 9.605,
      lon: 77.164,
      delivers: true,
      phone: '9000000202',
    );
    const c = Store(
      id: 's3',
      ownerId: 'demo-c',
      name: 'Puttady Farm Inputs',
      place: 'Puttady',
      lat: 9.735,
      lon: 77.180,
      phone: '9000000203',
    );
    _stores.addAll([a, b, c]);
    void p(
      Store s,
      String chem,
      String brand,
      String pack,
      double price,
      int stock,
    ) => _products.add(
      StoreProduct(
        id: _id('p'),
        store: s,
        chemical: _chem(chem),
        brand: brand,
        packSize: pack,
        price: price,
        stock: stock,
      ),
    );
    p(a, 'c1', 'Brand A', '500 g', 385, 30);
    p(b, 'c1', 'Brand B', '500 g', 402, 42);
    p(c, 'c1', 'Brand A', '500 g', 398, 3);
    p(a, 'c2', 'Brand C', '1 kg', 330, 20);
    p(b, 'c2', 'Brand C', '1 kg', 318, 0);
    p(b, 'c3', 'Brand D', '1 L', 690, 12);
    p(c, 'c3', 'Brand E', '1 L', 655, 8);
    p(a, 'c5', 'Brand C', '250 g', 220, 15);
    p(b, 'c5', 'Brand B', '250 g', 210, 18);
    p(c, 'c6', 'Brand F', '1 kg', 160, 25);
    p(a, 'c9', 'Local', '50 kg', 450, 40);
    p(b, 'c12', 'Brand G', '50 kg', 1750, 10);
    p(c, 'c13', 'Brand G', '1 kg', 145, 60);
    p(a, 'c14', 'Brand H', '150 ml', 2150, 6);
    p(b, 'c14', 'Brand J', '150 ml', 2080, 9);
    p(b, 'c15', 'Brand K', '100 g', 640, 14);
    p(c, 'c15', 'Brand K', '100 g', 655, 5);
    p(a, 'c16', 'Brand L', '100 g', 590, 10);
    p(c, 'c17', 'Brand M', '100 g', 310, 12);
    p(b, 'c19', 'Brand N', '250 ml', 520, 8);
    p(a, 'c24', 'Brand P', '500 g', 980, 7);
    p(b, 'c25', 'Brand Q', '250 g', 1150, 9);
    p(c, 'c25', 'Brand Q', '250 g', 1180, 4);
    p(a, 'c26', 'Brand R', '500 ml', 420, 12);
    p(c, 'c27', 'Brand F', '1 kg', 240, 10);
    p(a, 'c29', 'Local', '50 kg', 1450, 20);
  }

  @override
  Future<List<Chemical>> chemicals() async => demoChemicals;

  @override
  Future<List<ProductOffer>> search(
    String query,
    double lat,
    double lon,
  ) async => [
    for (final p in _products)
      if (p.chemical.matches(query))
        ProductOffer(p, distanceKm(lat, lon, p.store.lat, p.store.lon)),
  ];

  @override
  Future<Booking> book(
    StoreProduct product,
    int quantity,
    BookingMode mode,
    Profile planter,
  ) async {
    final b = Booking(
      id: _id('b'),
      product: product,
      planterId: planter.id,
      planterName: planter.name,
      quantity: quantity,
      mode: mode,
      status: BookingStatus.reserved,
      createdAt: DateTime.now(),
    );
    _bookings.add(b);
    return b;
  }

  @override
  Future<List<Booking>> myBookings(String planterId) async => _bookings
      .where((b) => b.planterId == planterId)
      .toList()
      .reversed
      .toList();

  @override
  Future<Store?> myStore(String ownerId) async {
    for (final s in _stores) {
      if (s.ownerId == ownerId) return s;
    }
    return null;
  }

  @override
  Future<Store> saveStore(Store store) async {
    final i = _stores.indexWhere((s) => s.ownerId == store.ownerId);
    final saved = Store(
      id: i >= 0 ? _stores[i].id : _id('s'),
      ownerId: store.ownerId,
      name: store.name,
      place: store.place,
      lat: store.lat,
      lon: store.lon,
      delivers: store.delivers,
      phone: store.phone,
    );
    if (i >= 0) {
      _stores[i] = saved;
    } else {
      _stores.add(saved);
      _seedNewStore(saved);
    }
    return saved;
  }

  /// A new demo store gets two products and one booking so the portal has something to show.
  void _seedNewStore(Store s) {
    final p1 = StoreProduct(
      id: _id('p'),
      store: s,
      chemical: _chem('c1'),
      brand: 'Brand B',
      packSize: '500 g',
      price: 395,
      stock: 25,
    );
    final p2 = StoreProduct(
      id: _id('p'),
      store: s,
      chemical: _chem('c3'),
      brand: 'Brand D',
      packSize: '1 L',
      price: 670,
      stock: 10,
    );
    _products.addAll([p1, p2]);
    _bookings.add(
      Booking(
        id: _id('b'),
        product: p1,
        planterId: 'demo-joseph',
        planterName: 'Joseph · Vandanmedu',
        quantity: 2,
        mode: BookingMode.pickup,
        status: BookingStatus.reserved,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<List<StoreProduct>> storeProducts(String storeId) async =>
      _products.where((p) => p.store.id == storeId).toList();

  @override
  Future<void> saveProduct({
    String? id,
    required Store store,
    required Chemical chemical,
    required String brand,
    required String packSize,
    required double price,
    required int stock,
  }) async {
    final p = StoreProduct(
      id: id ?? _id('p'),
      store: store,
      chemical: chemical,
      brand: brand,
      packSize: packSize,
      price: price,
      stock: stock,
    );
    final i = id == null ? -1 : _products.indexWhere((x) => x.id == id);
    if (i >= 0) {
      _products[i] = p;
    } else {
      _products.add(p);
    }
  }

  @override
  Future<List<Booking>> storeBookings(String storeId) async => _bookings
      .where((b) => b.product.store.id == storeId)
      .toList()
      .reversed
      .toList();

  void _replace(Booking b) {
    final i = _bookings.indexWhere((x) => x.id == b.id);
    _bookings[i] = b;
  }

  @override
  Future<void> closeBooking(Booking b, double billAmount) async {
    _replace(b.copyWith(status: BookingStatus.closed, billAmount: billAmount));
    final pi = _products.indexWhere((p) => p.id == b.product.id);
    if (pi >= 0) {
      final p = _products[pi];
      _products[pi] = p.copyWith(
        stock: (p.stock - b.quantity).clamp(0, 1 << 30),
      );
    }
  }

  @override
  Future<void> cancelBooking(Booking b) async =>
      _replace(b.copyWith(status: BookingStatus.cancelled));
}

/// Supabase-backed catalog. Tables and rules: supabase/migrations.
class SupabaseInputsRepository implements InputsRepository {
  SupabaseInputsRepository(this._db);
  final SupabaseClient _db;

  static const _productSelect = '*, stores(*), chemicals(*)';

  Chemical _chem(Map<String, dynamic> r) => Chemical(
    r['id'] as String,
    r['name'] as String,
    (r['category'] as String?) ?? '',
    aliases: ((r['aliases'] as List?) ?? const []).cast<String>(),
  );

  Store _store(Map<String, dynamic> r) => Store(
    id: r['id'] as String,
    ownerId: r['owner_id'] as String,
    name: r['name'] as String,
    place: (r['place'] as String?) ?? '',
    lat: ((r['lat'] as num?) ?? 0).toDouble(),
    lon: ((r['lon'] as num?) ?? 0).toDouble(),
    delivers: (r['delivers'] as bool?) ?? false,
    phone: r['phone'] as String?,
  );

  StoreProduct productFromRow(Map<String, dynamic> r) => StoreProduct(
    id: r['id'] as String,
    store: _store(r['stores'] as Map<String, dynamic>),
    chemical: _chem(r['chemicals'] as Map<String, dynamic>),
    brand: r['brand'] as String,
    packSize: r['pack_size'] as String,
    price: (r['price'] as num).toDouble(),
    stock: r['stock'] as int,
  );

  Booking _booking(Map<String, dynamic> r) => Booking(
    id: r['id'] as String,
    product: productFromRow(r['store_products'] as Map<String, dynamic>),
    planterId: r['planter_id'] as String,
    planterName: (r['planter_name'] as String?) ?? '',
    quantity: r['quantity'] as int,
    mode: BookingMode.values.byName(r['mode'] as String),
    status: BookingStatus.values.byName(r['status'] as String),
    createdAt: DateTime.parse(r['created_at'] as String),
    billAmount: (r['bill_amount'] as num?)?.toDouble(),
    commissionPct: ((r['commission_pct'] as num?) ?? 3).toDouble(),
  );

  @override
  Future<List<Chemical>> chemicals() async =>
      (await _db.from('chemicals').select().order('name')).map(_chem).toList();

  @override
  Future<List<ProductOffer>> search(
    String query,
    double lat,
    double lon,
  ) async {
    final matching = (await chemicals())
        .where((c) => c.matches(query))
        .map((c) => c.id)
        .toList();
    if (matching.isEmpty) return [];
    final rows = await _db
        .from('store_products')
        .select(
          '*, stores!inner(*), chemicals(*)',
        ) // only approved stores (RLS)
        .inFilter('chemical_id', matching);
    return [
      for (final r in rows)
        () {
          final p = productFromRow(r);
          return ProductOffer(
            p,
            distanceKm(lat, lon, p.store.lat, p.store.lon),
          );
        }(),
    ];
  }

  @override
  Future<Booking> book(
    StoreProduct product,
    int quantity,
    BookingMode mode,
    Profile planter,
  ) async {
    final row = await _db
        .from('bookings')
        .insert({
          'product_id': product.id,
          'planter_id': planter.id,
          'planter_name': planter.name,
          'quantity': quantity,
          'mode': mode.name,
        })
        .select('*, store_products($_productSelect)')
        .single();
    return _booking(row);
  }

  @override
  Future<List<Booking>> myBookings(String planterId) async =>
      (await _db
              .from('bookings')
              .select('*, store_products($_productSelect)')
              .eq('planter_id', planterId)
              .order('created_at', ascending: false))
          .map(_booking)
          .toList();

  @override
  Future<Store?> myStore(String ownerId) async {
    final r = await _db
        .from('stores')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at')
        .limit(1)
        .maybeSingle();
    return r == null ? null : _store(r);
  }

  @override
  Future<Store> saveStore(Store s) async {
    final row = {
      'owner_id': s.ownerId,
      'name': s.name,
      'place': s.place,
      'address': s.place,
      'lat': s.lat,
      'lon': s.lon,
      'delivers': s.delivers,
      'phone': s.phone,
    };
    final existing = await myStore(s.ownerId);
    final saved = existing == null
        ? await _db.from('stores').insert(row).select().single()
        : await _db
              .from('stores')
              .update(row)
              .eq('id', existing.id)
              .select()
              .single();
    return _store(saved);
  }

  @override
  Future<List<StoreProduct>> storeProducts(String storeId) async =>
      (await _db
              .from('store_products')
              .select(_productSelect)
              .eq('store_id', storeId))
          .map(productFromRow)
          .toList();

  @override
  Future<void> saveProduct({
    String? id,
    required Store store,
    required Chemical chemical,
    required String brand,
    required String packSize,
    required double price,
    required int stock,
  }) async {
    final row = {
      'store_id': store.id,
      'chemical_id': chemical.id,
      'brand': brand,
      'pack_size': packSize,
      'price': price,
      'stock': stock,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (id == null) {
      await _db.from('store_products').insert(row);
    } else {
      await _db.from('store_products').update(row).eq('id', id);
    }
  }

  @override
  Future<List<Booking>> storeBookings(String storeId) async {
    final ids = (await storeProducts(storeId)).map((p) => p.id).toList();
    if (ids.isEmpty) return [];
    return (await _db
            .from('bookings')
            .select('*, store_products($_productSelect)')
            .inFilter('product_id', ids)
            .order('created_at', ascending: false))
        .map(_booking)
        .toList();
  }

  @override
  Future<void> closeBooking(Booking b, double billAmount) async {
    await _db
        .from('bookings')
        .update({
          'status': 'closed',
          'bill_amount': billAmount,
          'closed_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', b.id);
    await _db
        .from('store_products')
        .update({'stock': (b.product.stock - b.quantity).clamp(0, 1 << 30)})
        .eq('id', b.product.id);
  }

  @override
  Future<void> cancelBooking(Booking b) async =>
      _db.from('bookings').update({'status': 'cancelled'}).eq('id', b.id);
}
