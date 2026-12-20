import 'dart:typed_data';

/// A lot photo is either uploaded (url) or held in memory (demo mode / before upload).
class LotPhoto {
  const LotPhoto({this.url, this.bytes});
  final String? url;
  final Uint8List? bytes;
}

enum LotStatus { open, sold, withdrawn }

enum QuoteStatus { pending, accepted, rejected, countered, expired }

/// Cardamom size grades used in the trade. "Cardamom bulk" is an ungraded
/// lot straight from the dryer, which is how most planters sell.
const sizeGrades = [
  'Cardamom bulk',
  '8 mm bold',
  '7.5–8 mm',
  '7–8 mm',
  '7–7.5 mm',
  '6.5–7 mm',
  '6–7 mm',
  'Below 6 mm',
  'Fruits / rejection',
  'Splits & seeds',
];

/// Typical liter weight (g/L) for each grade, used as the form default so a
/// planter who has no measuring jug can still post. Based on common trade
/// figures (AGEB ≥435, AGB ≥415, AGS ≥385, AGS1 ≥350); the planter can edit it.
const typicalLiterWeight = {
  'Cardamom bulk': 410,
  '8 mm bold': 450,
  '7.5–8 mm': 440,
  '7–8 mm': 430,
  '7–7.5 mm': 420,
  '6.5–7 mm': 400,
  '6–7 mm': 390,
  'Below 6 mm': 360,
  'Fruits / rejection': 320,
  'Splits & seeds': 300,
};

/// Default moisture (%) of properly dried cardamom (AGMARK limit is 10%).
const typicalMoisturePct = 10.0;

/// What a lot is: cardamom (default) or black pepper (migration 0045).
const lotCropCardamom = 'cardamom';
const lotCropPepper = 'pepper';
const lotCrops = [lotCropCardamom, lotCropPepper];

/// Black pepper trade grades (ungarbled straight from drying is the most
/// common sale by planters).
const pepperGrades = [
  'Pepper ungarbled',
  'Garbled MG 1',
  'TGEB (bold)',
  'TGSEB (extra bold)',
  'Light pepper',
  'Pinheads',
];

/// Typical bulk density (g/L) for pepper grades; the planter can edit it.
const pepperLiterWeight = {
  'Pepper ungarbled': 550,
  'Garbled MG 1': 560,
  'TGEB (bold)': 570,
  'TGSEB (extra bold)': 580,
  'Light pepper': 400,
  'Pinheads': 300,
};

/// Default moisture (%) of dried black pepper (trade limit about 11%).
const pepperMoisturePct = 11.0;

List<String> gradesFor(String crop) =>
    crop == lotCropPepper ? pepperGrades : sizeGrades;

int? literWeightFor(String crop, String grade) => crop == lotCropPepper
    ? pepperLiterWeight[grade]
    : typicalLiterWeight[grade];

double moistureFor(String crop) =>
    crop == lotCropPepper ? pepperMoisturePct : typicalMoisturePct;

/// Colour values stored in the database; labels come from the string table.
const lotColours = ['dark_green', 'light_green', 'mixed'];

/// What the planter fills in to post a lot.
class LotDraft {
  const LotDraft({
    required this.quantityKg,
    required this.sizeGrade,
    required this.colour,
    required this.place,
    this.literWeight,
    this.moisturePct,
    this.askingPrice,
    this.photos = const [],
    this.kind = lotKindPlanter,
    this.crop = lotCropCardamom,
  });
  final double quantityKg;
  final String sizeGrade;
  final String colour;
  final String place;
  final int? literWeight;
  final double? moisturePct;
  final double? askingPrice;
  final List<Uint8List> photos;

  /// [lotKindPlanter] or [lotKindB2b].
  final String kind;

  /// [lotCropCardamom] or [lotCropPepper].
  final String crop;
}

/// A planter's lot, for local dealers.
const lotKindPlanter = 'planter';

/// A dealer's lot for B2B buyers from other states (migration 0043).
const lotKindB2b = 'b2b';

class Lot {
  const Lot({
    required this.id,
    required this.code,
    required this.planterId,
    required this.planterName,
    required this.place,
    required this.quantityKg,
    required this.sizeGrade,
    required this.colour,
    required this.status,
    required this.createdAt,
    this.literWeight,
    this.moisturePct,
    this.askingPrice,
    this.photos = const [],
    this.lastActivityAt,
    this.autoClosed = false,
    this.kind = lotKindPlanter,
    this.crop = lotCropCardamom,
  });
  final String id;
  final String code;
  final String planterId;
  final String planterName;
  final String place;
  final double quantityKg;
  final String sizeGrade;
  final String colour;
  final int? literWeight;
  final double? moisturePct;
  final double? askingPrice;
  final List<LotPhoto> photos;
  final LotStatus status;
  final DateTime createdAt;

  /// Last new quote, answer or edit; an open lot with nothing for
  /// [lotIdleLimit] closes by itself.
  final DateTime? lastActivityAt;

  /// Closed by the app because nothing happened for 3 days.
  final bool autoClosed;

  /// [lotKindPlanter] or [lotKindB2b].
  final String kind;

  bool get isB2b => kind == lotKindB2b;

  /// [lotCropCardamom] or [lotCropPepper].
  final String crop;
  bool get isPepper => crop == lotCropPepper;

  DateTime get activeAt => lastActivityAt ?? createdAt;

  /// When an open lot will close by itself.
  DateTime get closesAt => activeAt.add(lotIdleLimit);

  Lot copyWith({
    LotStatus? status,
    DateTime? lastActivityAt,
    bool? autoClosed,
  }) => Lot(
    id: id,
    code: code,
    planterId: planterId,
    planterName: planterName,
    place: place,
    quantityKg: quantityKg,
    sizeGrade: sizeGrade,
    colour: colour,
    literWeight: literWeight,
    moisturePct: moisturePct,
    askingPrice: askingPrice,
    photos: photos,
    status: status ?? this.status,
    createdAt: createdAt,
    lastActivityAt: lastActivityAt ?? this.lastActivityAt,
    autoClosed: autoClosed ?? this.autoClosed,
    kind: kind,
    crop: crop,
  );
}

/// An open lot with no new quote, answer or edit for this long closes.
const lotIdleLimit = Duration(days: 3);

/// The planter is warned this long before the lot closes.
const lotWarnBefore = Duration(hours: 12);

class QuoteDraft {
  const QuoteDraft({
    required this.lotId,
    required this.pricePerKg,
    required this.quantityKg,
    required this.pickupDate,
    required this.validUntil,
  });
  final String lotId;
  final double pricePerKg;
  final double quantityKg;
  final DateTime pickupDate;
  final DateTime validUntil;
}

class Quote {
  const Quote({
    required this.id,
    required this.lotId,
    required this.lotCode,
    required this.buyerId,
    required this.buyerName,
    required this.pricePerKg,
    required this.quantityKg,
    required this.validUntil,
    required this.status,
    this.pickupDate,
    this.createdAt,
    this.outcome,
  });
  final String id;
  final String lotId;
  final String lotCode;
  final DateTime? createdAt;

  /// What happened to the lot (from the buyer's quote history).
  final LotOutcome? outcome;
  final String buyerId;
  final String buyerName;
  final double pricePerKg;
  final double quantityKg;
  final DateTime? pickupDate;
  final DateTime validUntil;
  final QuoteStatus status;

  double get total => pricePerKg * quantityKg;

  /// A pending quote past its validity counts as expired.
  QuoteStatus effectiveStatus(DateTime now) =>
      status == QuoteStatus.pending && now.isAfter(validUntil)
      ? QuoteStatus.expired
      : status;

  Quote copyWith({QuoteStatus? status, LotOutcome? outcome, String? lotCode}) =>
      Quote(
        id: id,
        lotId: lotId,
        lotCode: lotCode ?? this.lotCode,
        createdAt: createdAt,
        outcome: outcome ?? this.outcome,
        buyerId: buyerId,
        buyerName: buyerName,
        pricePerKg: pricePerKg,
        quantityKg: quantityKg,
        pickupDate: pickupDate,
        validUntil: validUntil,
        status: status ?? this.status,
      );
}

/// A lot's result as shown to a buyer who quoted on it: grade, size and the
/// accepted price per kg. Never who sold or who bought.
class LotOutcome {
  const LotOutcome({
    required this.status,
    this.sizeGrade = '',
    this.quantityKg,
    this.soldPrice,
    this.soldAt,
  });
  final LotStatus status;
  final String sizeGrade;
  final double? quantityKg;
  final double? soldPrice;
  final DateTime? soldAt;
}
