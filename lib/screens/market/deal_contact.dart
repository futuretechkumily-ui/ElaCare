import 'package:material_ui/material_ui.dart';

import '../../contact/contact.dart';
import '../../state/app_state.dart';
import '../common/call_buttons.dart';
import '../common/location_actions.dart';
import '../../trust/trust.dart';
import '../trust/trust_widgets.dart';

/// Phone of the other side of an accepted quote, with Call / WhatsApp.
/// Shows nothing until the quote is accepted.
class DealContact extends StatefulWidget {
  const DealContact({
    super.key,
    required this.quoteId,
    required this.labelKey,
    this.b2b = false,
  });
  final String quoteId;

  /// A B2B deal: also offers the GST tax invoice.
  final bool b2b;

  /// 'call.dealer' for the planter, 'call.planter' for the buyer.
  final String labelKey;

  @override
  State<DealContact> createState() => _DealContactState();
}

class _DealContactState extends State<DealContact> {
  Future<Contact?>? _f;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _f ??= AppScope.of(context).contacts
        .dealContact(widget.quoteId)
        .catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureBuilder<Contact?>(
      future: _f,
      builder: (context, snap) {
        final c = snap.data;
        if (c == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${app.t(widget.labelKey)}: ${c.name}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              CallButtons(id: 'deal-${widget.quoteId}', phone: c.phone),
              if (c.lat != null && c.lon != null) ...[
                const SizedBox(height: 6),
                LocationActions(
                  id: 'deal-${widget.quoteId}',
                  lat: c.lat!,
                  lon: c.lon!,
                  label: c.name,
                ),
              ],
              const SizedBox(height: 6),
              TrustActions(
                context_: TrustContext.deal,
                ref: widget.quoteId,
                invoiceQuoteId: widget.b2b ? widget.quoteId : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Phone of the other side of an agri-input booking (store <-> planter).
class BookingContact extends StatefulWidget {
  const BookingContact({
    super.key,
    required this.bookingId,
    required this.labelKey,
  });
  final String bookingId;

  /// 'call.store' for the planter, 'call.planter' for the store.
  final String labelKey;

  @override
  State<BookingContact> createState() => _BookingContactState();
}

class _BookingContactState extends State<BookingContact> {
  Future<Contact?>? _f;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _f ??= AppScope.of(context).contacts
        .bookingContact(widget.bookingId)
        .catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FutureBuilder<Contact?>(
      future: _f,
      builder: (context, snap) {
        final c = snap.data;
        if (c == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${app.t(widget.labelKey)}: ${c.name}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              CallButtons(id: 'booking-${widget.bookingId}', phone: c.phone),
              if (c.lat != null && c.lon != null) ...[
                const SizedBox(height: 6),
                LocationActions(
                  id: 'booking-${widget.bookingId}',
                  lat: c.lat!,
                  lon: c.lon!,
                  label: c.name,
                ),
              ],
              const SizedBox(height: 6),
              TrustActions(
                context_: TrustContext.booking,
                ref: widget.bookingId,
              ),
            ],
          ),
        );
      },
    );
  }
}
