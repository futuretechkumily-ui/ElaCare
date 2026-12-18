import 'package:material_ui/material_ui.dart';

import '../common/load_error.dart';
import '../../inputs/models.dart';
import '../../state/app_state.dart';
import '../common/call_buttons.dart';
import '../common/location_actions.dart';
import '../../util/format.dart';
import '../market/deal_contact.dart';
import '../market/lot_widgets.dart';

Color bookingStatusColor(BookingStatus s) => switch (s) {
  BookingStatus.reserved => const Color(0xFF24507F),
  BookingStatus.closed => const Color(0xFF1E5B3A),
  BookingStatus.cancelled => const Color(0xFF9B2C2C),
};

/// Planter's input bookings.
class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  Future<List<Booking>>? _list;

  Future<List<Booking>> _fetch() {
    final app = AppScope.of(context);
    return app.inputs.myBookings(app.profile!.id);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _list ??= _fetch();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('inputs.myBookings'))),
      body: FutureBuilder<List<Booking>>(
        future: _list,
        builder: (context, snap) {
          if (snap.hasError) {
            return LoadError(
              error: snap.error!,
              onRetry: () => setState(() => _list = _fetch()),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.data!.isEmpty) {
            return Center(child: Text(app.t('inputs.noBookings')));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final b in snap.data!)
                Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        title: Text(
                          '${b.product.chemical.name} × ${b.quantity}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${b.product.store.name} · ${app.t(b.mode == BookingMode.pickup ? 'inputs.pickup' : 'inputs.delivery')}\n'
                          '${formatInr(b.billAmount ?? b.estimate)} · ${formatDate(b.createdAt)}',
                        ),
                        isThreeLine: true,
                        trailing: StatusChip(
                          label: app.t('booking.status.${b.status.name}'),
                          color: bookingStatusColor(b.status),
                        ),
                      ),
                      if (b.status != BookingStatus.cancelled)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: b.product.store.phone != null
                              ? CallButtons(
                                  id: 'booking-${b.id}',
                                  phone: b.product.store.phone!,
                                )
                              : BookingContact(
                                  bookingId: b.id,
                                  labelKey: 'call.store',
                                ),
                        ),
                      if (b.status != BookingStatus.cancelled &&
                          b.product.store.phone != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: LocationActions(
                            id: 'store-${b.id}',
                            lat: b.product.store.lat,
                            lon: b.product.store.lon,
                            label: b.product.store.name,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
