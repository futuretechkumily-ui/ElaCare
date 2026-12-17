import 'package:supabase_flutter/supabase_flutter.dart';

/// Someone the user may call or message on WhatsApp.
class Contact {
  const Contact({required this.name, required this.phone});
  final String name;

  /// Phone number as stored (+91…, 91…, or 10 digits).
  final String phone;
}

/// Phone numbers are shown only where a relationship exists:
/// advisors (public helpline), approved stores (business numbers, on the
/// store itself), and the other side of an accepted quote.
abstract class ContactRepository {
  /// Advisors a planter can call.
  Future<List<Contact>> advisors();

  /// The other party of an accepted quote, or null when the quote is not
  /// accepted or the caller is not part of it.
  Future<Contact?> dealContact(String quoteId);

  /// The other side of an agri-input booking: the store for the planter,
  /// the planter for the store. Null when cancelled or not the caller's.
  Future<Contact?> bookingContact(String bookingId);
}

class DemoContactRepository implements ContactRepository {
  @override
  Future<List<Contact>> advisors() async => const [
    Contact(name: 'Dr. Anitha (demo advisor)', phone: '+919000000001'),
  ];

  /// Demo: every accepted quote has a sample number.
  final Map<String, Contact> deals = {};

  @override
  Future<Contact?> dealContact(String quoteId) async =>
      deals[quoteId] ??
      const Contact(name: 'Demo contact', phone: '+919000000100');

  @override
  Future<Contact?> bookingContact(String bookingId) async =>
      const Contact(name: 'Demo contact', phone: '+919000000101');
}

class SupabaseContactRepository implements ContactRepository {
  SupabaseContactRepository(this._db);
  final SupabaseClient _db;

  @override
  Future<List<Contact>> advisors() async {
    final rows = await _db.rpc('advisor_contacts') as List;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        Contact(name: r['name'] as String, phone: r['phone'] as String),
    ];
  }

  @override
  Future<Contact?> dealContact(String quoteId) async {
    final rows =
        await _db.rpc('deal_contact', params: {'p_quote': quoteId}) as List;
    return _first(rows);
  }

  @override
  Future<Contact?> bookingContact(String bookingId) async {
    final rows = await _db.rpc(
      'booking_contact',
      params: {'p_booking': bookingId},
    ) as List;
    return _first(rows);
  }

  Contact? _first(List rows) {
    if (rows.isEmpty) return null;
    final r = rows.first as Map<String, dynamic>;
    final phone = r['phone'] as String?;
    if (phone == null || phone.isEmpty) return null;
    return Contact(name: (r['name'] as String?) ?? '', phone: phone);
  }
}

/// Digits only, with India's 91 in front: "+91 94470 12345" → "919447012345".
/// Returns null when it is not a 10-digit Indian mobile number.
String? waNumber(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.length == 12 && d.startsWith('91')) d = d.substring(2);
  if (d.length == 11 && d.startsWith('0')) d = d.substring(1);
  if (d.length != 10) return null;
  return '91$d';
}

/// tel: link for the dialer.
Uri telUri(String phone) =>
    Uri(scheme: 'tel', path: '+${waNumber(phone) ?? phone}');

/// WhatsApp chat link.
Uri waUri(String phone) => Uri.parse('https://wa.me/${waNumber(phone)}');
