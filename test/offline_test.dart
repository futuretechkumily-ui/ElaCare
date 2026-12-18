import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/advisory/crop_calendar.dart';
import 'package:highrange_agri/advisory/weather.dart';
import 'package:highrange_agri/auction/auction.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/offline/offline.dart';
import 'package:highrange_agri/services/auth_service.dart';
import 'package:highrange_agri/state/user_role.dart';
import 'package:highrange_agri/workforce/phrasebook.dart';
import 'package:highrange_agri/workforce/workforce.dart';
import 'package:material_ui/material_ui.dart';

class _FlakyWeather implements WeatherSource {
  bool down = false;
  @override
  Future<Forecast> forecast(double lat, double lon) async {
    if (down) throw Exception('no signal');
    return sampleForecast(DateTime(2026, 12, 14, 8));
  }
}

class _FlakyAuction implements AuctionRepository {
  bool down = false;
  @override
  Future<List<AuctionPrice>> recent(Crop crop, {int days = 30}) async {
    if (down) throw Exception('no signal');
    return DemoAuctionRepository(today: DateTime(2026, 12, 14))
        .recent(crop, days: days);
  }

  @override
  Future<void> save(AuctionPrice price) async {}

  @override
  Future<bool> importNow() async => false;
}

/// Demo workforce that can lose signal.
class _FlakyWorkforce extends DemoWorkforceRepository {
  bool down = false;
  void _check() {
    if (down) throw Exception('no signal');
  }

  @override
  Future<List<WorkerMessage>> messages(String farmId) async {
    _check();
    return super.messages(farmId);
  }

  @override
  Future<void> send(
    String farmId,
    Profile sender,
    Map<AppLang, String> texts,
  ) async {
    _check();
    return super.send(farmId, sender, texts);
  }

  @override
  Future<void> markDone(String messageId) async {
    _check();
    return super.markDone(messageId);
  }

  @override
  Future<void> checkIn(String farmId, Profile worker) async {
    _check();
    return super.checkIn(farmId, worker);
  }

  @override
  Future<bool> checkedInToday(String farmId, String workerId) async {
    _check();
    return super.checkedInToday(farmId, workerId);
  }
}

const _worker = Profile(
  id: 'w',
  name: 'Sunil',
  phone: '+91',
  role: UserRole.worker,
  lang: 'hi',
);

void main() {
  test('weather shows the saved forecast without signal', () async {
    final src = _FlakyWeather();
    final status = OfflineStatus();
    final cached = CachedWeatherSource(src, MemoryStore(), status);
    final live = await cached.forecast(9.6, 77.1);
    src.down = true;
    final saved = await cached.forecast(9.6, 77.1);
    expect(saved.hours.length, live.hours.length);
    expect(saved.hours.first.rainChance, live.hours.first.rainChance);
    expect(status.offline, isTrue);
    expect(status.savedAt, isNotNull);
    src.down = false;
    await cached.forecast(9.6, 77.1);
    expect(status.offline, isFalse);
  });

  test('nothing saved yet still reports the error', () async {
    final src = _FlakyWeather()..down = true;
    expect(
      CachedWeatherSource(src, MemoryStore(), OfflineStatus()).forecast(1, 1),
      throwsException,
    );
  });

  test('auction prices survive going offline', () async {
    final src = _FlakyAuction();
    final cached = CachedAuctionRepository(src, MemoryStore(), OfflineStatus());
    final live = await cached.recent(Crop.cardamom);
    src.down = true;
    final saved = await cached.recent(Crop.cardamom);
    expect(saved.first.avgPrice, live.first.avgPrice);
    expect(saved.first.day, live.first.day);
  });

  test('worker actions without signal are queued and sent later', () async {
    final inner = _FlakyWorkforce();
    final status = OfflineStatus();
    final repo = CachedWorkforceRepository(inner, MemoryStore(), status);
    await repo.join('123456', _worker);
    final farm = (await repo.workerFarm('w'))!;
    final tasks = (await repo.messages(farm))
        .where((m) => !m.fromWorker)
        .toList();

    inner.down = true;
    await repo.checkIn(farm, _worker);
    await repo.markDone(tasks.first.id);
    await repo.send(farm, _worker, composeReply(replies.first));
    expect(status.pending, 3);
    expect(await repo.checkedInToday(farm, 'w'), isTrue);
    final offlineView = await repo.messages(farm);
    expect(
      offlineView.firstWhere((m) => m.id == tasks.first.id).doneAt,
      isNotNull,
    );
    expect(offlineView.last.fromWorker, isTrue);

    inner.down = false;
    final online = await repo.messages(farm);
    expect(status.pending, 0);
    expect(online.firstWhere((m) => m.id == tasks.first.id).doneAt, isNotNull);
    expect(
      online.where((m) => m.fromWorker && m.senderName == 'Sunil'),
      hasLength(1),
    );
    expect(await inner.checkedInToday(farm, 'w'), isTrue);
  });

  testWidgets('banner appears only when offline or pending', (tester) async {
    final status = OfflineStatus();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: OfflineBanner(status: status, lang: AppLang.en),
        ),
      ),
    );
    expect(find.byKey(const Key('offline-banner')), findsNothing);
    status.usingSaved(DateTime(2026, 12, 14, 7, 5));
    status.setPending(2);
    await tester.pump();
    expect(
      find.textContaining('No internet. Showing data saved at 14/12 7:05'),
      findsOneWidget,
    );
    expect(find.textContaining('2 waiting to send'), findsOneWidget);
  });
}
