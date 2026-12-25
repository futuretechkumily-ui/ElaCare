import 'dart:typed_data';

import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../staff/staff.dart';
import '../../state/app_state.dart';
import '../common/app_theme.dart';

/// Phone GPS and front camera for punching. Tests replace both.
class StaffDevice {
  static Future<({double lat, double lon, double accuracy})?> Function()
  locate = _gps;
  static Future<Uint8List?> Function() selfie = _camera;

  static Future<({double lat, double lon, double accuracy})?> _gps() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      if (p == LocationPermission.denied ||
          p == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 25),
        ),
      );
      return (lat: pos.latitude, lon: pos.longitude, accuracy: pos.accuracy);
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List?> _camera() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 640,
      imageQuality: 70,
    );
    return x?.readAsBytes();
  }
}

const statusColors = {
  DayStatus.present: Color(0xFF2E7D32),
  DayStatus.working: Color(0xFF00897B),
  DayStatus.half: Color(0xFFF9A825),
  DayStatus.absent: Color(0xFFC62828),
  DayStatus.leave: Color(0xFF1565C0),
  DayStatus.off: Color(0xFF9E9E9E),
};

void staffToast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

/// Message for a [StaffException] (or a general error).
String staffErrorText(AppState app, Object e, {int radius = 100}) {
  if (e is StaffException) {
    if (e.code == 'too_far') {
      return app
          .t('stf.err.too_far')
          .replaceAll('{n}', '${e.distance ?? '?'}')
          .replaceAll('{r}', '$radius');
    }
    final key = 'stf.err.${e.code}';
    final t = app.t(key);
    return t == key ? app.t('error.generic') : t;
  }
  return app.t('error.generic');
}

String statusLabel(AppState app, DayInfo i) => switch (i.status) {
  DayStatus.present => app.t('stf.st.present'),
  DayStatus.working => app.t('stf.st.working'),
  DayStatus.half => app.t('stf.st.half'),
  DayStatus.absent => app.t('stf.st.absent'),
  DayStatus.leave => app.t('stf.st.leave'),
  DayStatus.off => app.t('stf.st.off'),
  DayStatus.notYet => app.t('stf.st.notYet'),
  DayStatus.future => '',
};

/// Month header with previous / next buttons.
class MonthBar extends StatelessWidget {
  const MonthBar({super.key, required this.month, required this.onChange});
  final DateTime month;
  final ValueChanged<DateTime> onChange;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Row(
      children: [
        IconButton(
          key: const Key('stf-prev'),
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChange(DateTime(month.year, month.month - 1)),
        ),
        Expanded(
          child: Text(
            '${app.t('month.${month.month}')} ${month.year}',
            key: const Key('stf-month'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          key: const Key('stf-next'),
          icon: const Icon(Icons.chevron_right),
          onPressed: () => onChange(DateTime(month.year, month.month + 1)),
        ),
      ],
    );
  }
}

/// A month of coloured day boxes (Monday first).
class StaffMonthGrid extends StatelessWidget {
  const StaffMonthGrid({
    super.key,
    required this.month,
    required this.info,
    this.onTap,
  });
  final DateTime month;
  final DayInfo Function(DateTime day) info;
  final ValueChanged<DateTime>? onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final first = DateTime(month.year, month.month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final cells = <Widget>[
      for (var w = 1; w <= 7; w++)
        Center(
          child: Text(
            app.t('stf.wd.$w'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= days; d++)
        _cell(context, DateTime(month.year, month.month, d)),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1,
      mainAxisSpacing: 3,
      crossAxisSpacing: 3,
      children: cells,
    );
  }

  Widget _cell(BuildContext context, DateTime d) {
    final i = info(d);
    final color = statusColors[i.status];
    return InkWell(
      key: Key('stf-day-${d.day}'),
      onTap: onTap == null ? null : () => onTap!(d),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        decoration: BoxDecoration(
          color: color?.withValues(alpha: 0.18),
          border: Border.all(
            color: color ?? const Color(0xFFE0E0E0),
            width: i.marked ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                '${d.day}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: context.ink(color ?? const Color(0xFF757575)),
                ),
              ),
            ),
            if (i.late)
              const Positioned(
                right: 3,
                top: 3,
                child: CircleAvatar(
                  radius: 3,
                  backgroundColor: Color(0xFFEF6C00),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Colour key under the calendar.
class StatusLegend extends StatelessWidget {
  const StatusLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    Widget dot(Color c, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 5, backgroundColor: c),
        const SizedBox(width: 4),
        Text(t, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      children: [
        dot(statusColors[DayStatus.present]!, app.t('stf.st.present')),
        dot(statusColors[DayStatus.half]!, app.t('stf.st.half')),
        dot(statusColors[DayStatus.absent]!, app.t('stf.st.absent')),
        dot(statusColors[DayStatus.leave]!, app.t('stf.st.leave')),
        dot(statusColors[DayStatus.off]!, app.t('stf.st.off')),
        dot(const Color(0xFFEF6C00), app.t('stf.late')),
      ],
    );
  }
}

/// Present / half / absent / late / hours line for a month.
class SummaryLine extends StatelessWidget {
  const SummaryLine({super.key, required this.s});
  final MonthSummary s;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    Widget chip(String k, String v) => Chip(
      visualDensity: VisualDensity.compact,
      label: Text('${app.t(k)} $v'),
    );
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        chip('stf.st.present', '${s.present}'),
        chip('stf.st.half', '${s.half}'),
        chip('stf.st.absent', '${s.absent}'),
        chip('stf.st.leave', '${s.leave}'),
        chip('stf.late', '${s.late}'),
        chip('stf.hours', hoursText(s.minutes)),
      ],
    );
  }
}

/// A selfie thumbnail (loads a short-lived link).
class SelfieThumb extends StatefulWidget {
  const SelfieThumb({super.key, required this.path});
  final String path;

  @override
  State<SelfieThumb> createState() => _SelfieThumbState();
}

class _SelfieThumbState extends State<SelfieThumb> {
  Future<String?>? _url;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _url ??= AppScope.of(context).staff.selfieUrl(widget.path);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: _url,
    builder: (context, snap) {
      final url = snap.data;
      if (url == null) {
        return const CircleAvatar(child: Icon(Icons.face_outlined));
      }
      return GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) =>
              Dialog(child: Image.network(url, fit: BoxFit.contain)),
        ),
        child: CircleAvatar(backgroundImage: NetworkImage(url)),
      );
    },
  );
}

/// One punch row: time, in/out, distance or "added by owner".
class PunchTile extends StatelessWidget {
  const PunchTile({super.key, required this.p});
  final Punch p;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final sub = [
      if (p.byOwner) app.t('stf.byOwner'),
      if (p.distanceM != null)
        app.t('stf.distance').replaceAll('{n}', '${p.distanceM}'),
      if (p.late) app.t('stf.late'),
      if ((p.note ?? '').isNotEmpty) p.note!,
    ].join(' · ');
    return ListTile(
      key: Key('punch-${p.id}'),
      contentPadding: EdgeInsets.zero,
      leading: p.selfiePath == null
          ? CircleAvatar(
              child: Icon(p.isIn ? Icons.login : Icons.logout, size: 20),
            )
          : SelfieThumb(path: p.selfiePath!),
      title: Text(
        '${clockText(p.at)}  ${app.t(p.isIn ? 'stf.in' : 'stf.out')}',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: p.late ? context.ink(Color(0xFFEF6C00)) : null,
        ),
      ),
      subtitle: sub.isEmpty ? null : Text(sub),
    );
  }
}
