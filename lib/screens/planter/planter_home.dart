import 'package:material_ui/material_ui.dart';

import '../account/extras_screens.dart';

import '../labour/planter_labour_screen.dart';
import '../dryer/dryer_planter.dart';
import '../../advisory/crop_calendar.dart';
import '../../advisory/farm.dart';
import '../../advisory/places.dart';
import '../../advisory/season_alerts.dart';
import '../../advisory/weather.dart';
import '../../state/app_state.dart';
import '../market/lot_widgets.dart';
import '../market/my_lots_screen.dart';
import '../doctor/crop_doctor_screen.dart';
import '../auction/auction_screen.dart';
import '../inputs/inputs_search_screen.dart';
import '../workforce/workers_screen.dart';
import '../diary/diary_screen.dart';
import '../soil/soil_screen.dart';
import '../worksheet/worksheet_screen.dart';
import '../common/brand.dart';
import '../groups/group_orders_screen.dart';
import 'farm_setup_screen.dart';
import 'farms_screen.dart';
import '../notify/notifications_screen.dart';
import '../../offline/offline.dart';
import '../account/account_screen.dart';
import '../common/voice_widgets.dart';
import '../family/family_screen.dart';
import '../posts/posts_screens.dart';
import '../todo/todo_screens.dart';
import '../common/app_theme.dart';

const _green = Color(0xFF1E5B3A);

/// Planter's home: weather, spray advice, upcoming calendar tasks, shortcuts.
class PlanterHome extends StatefulWidget {
  const PlanterHome({super.key, this.clock});

  /// For tests.
  final DateTime Function()? clock;

  @override
  State<PlanterHome> createState() => _PlanterHomeState();
}

class _PlanterHomeState extends State<PlanterHome> {
  FarmProfile? _farm;
  bool _loadingFarm = true;
  Future<Forecast>? _forecast;
  bool _showMore = false;
  String _sayNow = '';

  DateTime get _now => widget.clock?.call() ?? DateTime.now();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadingFarm) _loadFarm();
  }

  Future<void> _loadFarm() async {
    final app = AppScope.of(context);
    final farm = await app.farms.load(app.profile!.id);
    if (!mounted) return;
    setState(() {
      _farm = farm;
      _loadingFarm = false;
      _forecast = farm == null ? null : _fetchForecast(app, farm);
    });
  }

  Future<Forecast> _fetchForecast(AppState app, FarmProfile farm) async {
    try {
      return await app.weather.forecast(farm.place.lat, farm.place.lon);
    } catch (_) {
      return sampleForecast(_now);
    }
  }

  Future<void> _editFarm() async {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    if (_farm == null) {
      await nav.push<FarmProfile>(
        MaterialPageRoute(builder: (_) => const FarmSetupScreen()),
      );
    } else {
      await nav.push<FarmProfile>(
        MaterialPageRoute(builder: (_) => const FarmsScreen()),
      );
    }
    // Reload: the planter may have edited, switched, added or removed farms.
    final farm = await app.farms.load(app.profile!.id);
    if (!mounted) return;
    setState(() {
      _farm = farm;
      _forecast = farm == null ? null : _fetchForecast(app, farm);
    });
  }

  String _dayLabel(AppState app, DateTime d) {
    final today = DateTime(_now.year, _now.month, _now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return app.t('today');
    if (day == today.add(const Duration(days: 1))) return app.t('tomorrow');
    return formatDate(d);
  }

  String _time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.profile!;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        leading: const Padding(
          padding: EdgeInsets.all(8),
          child: ElaLogo(key: Key('home-logo'), size: 40),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.name),
            Text(
              [appName(app.lang), if (_farm != null) _farm!.label].join(' · '),
              style: const TextStyle(fontSize: 12, color: Color(0xFFCFE3D3)),
            ),
          ],
        ),
        actions: [
          SpeakButton(
            key: const Key('speak-home'),
            text: () => _sayNow.isEmpty ? app.t('voice.homeEmpty') : _sayNow,
          ),
          const NotificationBell(),
          IconButton(
            tooltip: app.t('farm.title'),
            icon: const Icon(Icons.agriculture_outlined),
            onPressed: _editFarm,
          ),
          const AccountButton(),
        ],
      ),
      bottomNavigationBar: OfflineBanner(status: app.offline, lang: app.lang),
      body: _loadingFarm
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_farm == null)
                  Card(
                    child: ListTile(
                      key: const Key('setup-farm'),
                      leading: Icon(
                        Icons.agriculture_outlined,
                        color: context.ink(_green),
                      ),
                      title: Text(
                        app.t('farm.setup'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(app.t('farm.setupHint')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _editFarm,
                    ),
                  ),
                if (app.simpleHome) ...[
                  _bigButtons(app),
                  const SizedBox(height: 8),
                ],
                if (_farm != null) ...[
                  FutureBuilder<Forecast>(
                    future: _forecast,
                    builder: (context, snap) {
                      if (snap.hasError) return const SizedBox.shrink();
                      if (!snap.hasData) {
                        return const Card(
                          child: SizedBox(
                            height: 120,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        );
                      }
                      final alerts = seasonAlerts(
                        WeatherSummary.of(snap.data!, _now),
                        _now,
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final a in alerts) SeasonAlertCard(alert: a),
                          _weatherSection(app, snap.data!),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _tasksSection(app, _farm!),
                ],
                const SizedBox(height: 8),
                const AuctionSummaryCard(),
                const SizedBox(height: 8),
                if (!app.simpleHome || _showMore)
                  _shortcuts(app)
                else
                  OutlinedButton.icon(
                    key: const Key('home-more'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      foregroundColor: context.ink(_green),
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.apps),
                    label: Text(app.t('home.more')),
                    onPressed: () => setState(() => _showMore = true),
                  ),
                const SizedBox(height: 8),
                const LatestPostCard(),
                const PoweredBy(),
              ],
            ),
    );
  }

  Widget _weatherSection(AppState app, Forecast f) {
    final now = f.from(_now, 6);
    final advice = sprayAdvice(f, _now);
    final current = now.isEmpty ? null : now.first;
    final maxRain = now.isEmpty
        ? 0
        : now.map((h) => h.rainChance).reduce((a, b) => a > b ? a : b);
    final postpone = advice.status == SprayStatus.postpone;
    _sayNow = [
      if (current != null)
        app
            .t('voice.weather')
            .replaceAll('{t}', '${current.tempC.round()}')
            .replaceAll('{rain}', '${maxRain.round()}'),
      app.t(postpone ? 'spray.postpone' : 'spray.go'),
      app.t(advice.reasonKey ?? 'spray.dryHours'),
      if (advice.fungalRisk) app.t('risk.fungal'),
    ].join('. ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (current != null)
          Card(
            color: _green,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  _stat('${current.tempC.round()}°C', app.t('weather.title')),
                  _stat(
                    '${current.humidity.round()}%',
                    app.t('weather.humidity'),
                  ),
                  _stat('${maxRain.round()}%', app.t('weather.rain6h')),
                ],
              ),
            ),
          ),
        if (f.isSample)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Text(
              app.t('weather.sample'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Card(
          key: const Key('spray-advice'),
          color: postpone
              ? context.tint(Color(0xFFFBEDE1))
              : context.tint(Color(0xFFE6F0E8)),
          child: ListTile(
            leading: Icon(
              postpone ? Icons.umbrella_outlined : Icons.check_circle_outline,
              color: postpone
                  ? context.ink(Color(0xFF8C3D12))
                  : context.ink(_green),
            ),
            title: Text(
              app.t(postpone ? 'spray.postpone' : 'spray.go'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              [
                app.t(advice.reasonKey ?? 'spray.dryHours'),
                if (postpone)
                  advice.nextWindow == null
                      ? app.t('spray.noWindow')
                      : '${app.t('spray.nextWindow')}: ${_dayLabel(app, advice.nextWindow!)} ${_time(advice.nextWindow!)}',
              ].join('\n'),
            ),
          ),
        ),
        if (advice.fungalRisk)
          Card(
            color: context.tint(Color(0xFFFBEAEA)),
            child: ListTile(
              leading: Icon(
                Icons.warning_amber_outlined,
                color: context.ink(Color(0xFF9B2C2C)),
              ),
              title: Text(app.t('risk.fungal')),
            ),
          ),
      ],
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFCFE3D3), fontSize: 12),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );

  Widget _tasksSection(AppState app, FarmProfile farm) {
    final tasks = upcomingTasks(
      farm.cropAges,
      _now,
      days: 120,
    ).take(4).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    app.t('tasks.upcoming'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('full-calendar'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CalendarScreen(
                        farm: farm,
                        now: _now,
                        forecast: _forecast,
                      ),
                    ),
                  ),
                  child: Text(app.t('tasks.all')),
                ),
              ],
            ),
            for (final t in tasks)
              TaskTile(
                task: t,
                onTap: t.template.chemical == null
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => InputsSearchScreen(
                            lat: farm.place.lat,
                            lon: farm.place.lon,
                            initialQuery: t.template.chemical!,
                          ),
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  /// Four big picture buttons for the simple home.
  Widget _bigButtons(AppState app) {
    final place = _farm?.place ?? idukkiPlaces.first;
    Widget big(
      String key,
      IconData icon,
      String label,
      Color bg,
      Widget Function() screen,
    ) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            key: Key(key),
            borderRadius: BorderRadius.circular(18),
            onTap: () => _open(screen()),
            child: SizedBox(
              height: 128,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 52, color: Colors.white),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Column(
      key: const Key('big-buttons'),
      children: [
        Row(
          children: [
            big(
              'big-price',
              Icons.currency_rupee,
              app.t('home.bigPrice'),
              const Color(0xFF1E5B3A),
              () => const AuctionScreen(),
            ),
            big(
              'big-doctor',
              Icons.local_florist_outlined,
              app.t('home.bigDoctor'),
              const Color(0xFF9B2C2C),
              () => CropDoctorScreen(
                lat: place.lat,
                lon: place.lon,
                defaultCrop: _farm?.crops.keys.first ?? Crop.cardamom,
              ),
            ),
          ],
        ),
        Row(
          children: [
            big(
              'big-sell',
              Icons.sell_outlined,
              app.t('home.bigSell'),
              const Color(0xFF8A5A12),
              () => const MyLotsScreen(),
            ),
            big(
              'big-sheet',
              Icons.fact_check_outlined,
              app.t('home.bigSheet'),
              const Color(0xFF24507F),
              () => const WorksheetScreen(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _shortcuts(AppState app) {
    Widget tile(String key, IconData icon, String title, Widget? screen) =>
        Card(
          child: ListTile(
            key: Key(key),
            leading: Icon(icon, color: context.ink(_green)),
            title: Text(title),
            subtitle: screen == null ? Text(app.t('comingSoon')) : null,
            trailing: screen == null ? null : const Icon(Icons.chevron_right),
            onTap: screen == null
                ? null
                : () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => screen)),
          ),
        );
    return Column(
      children: [
        tile(
          'feature-myLots',
          Icons.sell_outlined,
          app.t('sell.title'),
          const MyLotsScreen(),
        ),
        tile(
          'feature-inputs',
          Icons.storefront_outlined,
          app.t('inputs.title'),
          InputsSearchScreen(
            lat: (_farm?.place ?? idukkiPlaces.first).lat,
            lon: (_farm?.place ?? idukkiPlaces.first).lon,
          ),
        ),
        tile(
          'feature-groups',
          Icons.groups_outlined,
          app.t('grp.title'),
          GroupOrdersScreen(
            lat: (_farm?.place ?? idukkiPlaces.first).lat,
            lon: (_farm?.place ?? idukkiPlaces.first).lon,
          ),
        ),
        tile(
          'feature-doctor',
          Icons.document_scanner_outlined,
          app.t('doctor.title'),
          CropDoctorScreen(
            lat: (_farm?.place ?? idukkiPlaces.first).lat,
            lon: (_farm?.place ?? idukkiPlaces.first).lon,
            defaultCrop: _farm?.crops.keys.first ?? Crop.cardamom,
          ),
        ),
        tile(
          'feature-labour',
          Icons.engineering_outlined,
          app.t('lab.planterTile'),
          PlanterLabourScreen(place: _farm?.place),
        ),
        tile(
          'feature-dryer',
          Icons.local_fire_department_outlined,
          app.t('dry.finder'),
          DryerFinderScreen(
            lat: (_farm?.place ?? idukkiPlaces.first).lat,
            lon: (_farm?.place ?? idukkiPlaces.first).lon,
          ),
        ),
        tile(
          'feature-mydrying',
          Icons.inventory_outlined,
          app.t('dry.myDrying'),
          const MyDryingScreen(),
        ),
        tile(
          'feature-workers',
          Icons.translate,
          app.t('workers.title'),
          const WorkersScreen(),
        ),
        tile(
          'feature-sheet',
          Icons.fact_check_outlined,
          app.t('sheet.title'),
          const WorksheetScreen(),
        ),
        tile(
          'feature-todo',
          Icons.event_note_outlined,
          app.t('todo.title'),
          WorkPlanScreen(farm: _farm),
        ),
        tile(
          'feature-diary',
          Icons.menu_book_outlined,
          app.t('diary.title'),
          const DiaryScreen(),
        ),
        tile(
          'feature-family',
          Icons.family_restroom,
          app.t('fam.title'),
          const FamilyScreen(),
        ),
        tile(
          'feature-soil',
          Icons.science_outlined,
          app.t('soil.title'),
          SoilScreen(
            lat: (_farm?.place ?? idukkiPlaces.first).lat,
            lon: (_farm?.place ?? idukkiPlaces.first).lon,
          ),
        ),
        tile(
          'feature-dealers',
          Icons.sell_outlined,
          app.t('dealers.title'),
          NearbyDealersScreen(
            lat: (_farm?.place ?? idukkiPlaces.first).lat,
            lon: (_farm?.place ?? idukkiPlaces.first).lon,
          ),
        ),
        tile(
          'feature-posts',
          Icons.campaign_outlined,
          app.t('post.title'),
          const PostsScreen(),
        ),
      ],
    );
  }
}

/// One calendar task row.
class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.task, this.onTap});
  final CalendarTask task;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = task.template;
    final color = switch (t.kind) {
      TaskKind.fertilizer => const Color(0xFF8A5A12),
      TaskKind.spray => const Color(0xFF24507F),
      TaskKind.care => _green,
    };
    return InkWell(
      key: Key('task-${t.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                formatDate(task.due),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.ink(color),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.t(t.titleKey),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    [
                      app.t('crop.${t.crop.name}'),
                      app.t('kind.${t.kind.name}'),
                      ?t.chemical,
                    ].join(' · '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.storefront_outlined,
                size: 18,
                color: context.ink(_green),
              ),
          ],
        ),
      ),
    );
  }
}

/// A weather-based season alert (Fusarium rounds, lime timing).
class SeasonAlertCard extends StatelessWidget {
  const SeasonAlertCard({super.key, required this.alert});
  final SeasonAlert alert;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Card(
      key: Key('season-${alert.kind.name}'),
      color: context.tint(Color(0xFFFFF4E0)),
      child: ListTile(
        leading: Icon(
          alert.isFungal
              ? Icons.coronavirus_outlined
              : Icons.landscape_outlined,
          color: context.ink(Color(0xFF9C5B00)),
        ),
        title: Text(
          app.t(alert.titleKey),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(app.t(alert.bodyKey)),
      ),
    );
  }
}

/// Twelve-month calendar for the farm, by month and by weather.
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({
    super.key,
    required this.farm,
    required this.now,
    this.forecast,
  });
  final FarmProfile farm;
  final DateTime now;
  final Future<Forecast>? forecast;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tasks = upcomingTasks(farm.cropAges, now);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(app.t('tasks.all')),
          bottom: TabBar(
            tabs: [
              Tab(key: const Key('cal-by-month'), text: app.t('cal.byMonth')),
              Tab(
                key: const Key('cal-by-weather'),
                text: app.t('cal.byWeather'),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  app.t('tasks.draftNote'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                for (final t in tasks) TaskTile(task: t),
              ],
            ),
            FutureBuilder<Forecast>(
              future: forecast,
              builder: (context, snap) {
                if (forecast == null) {
                  return Center(child: Text(app.t('cal.noWeather')));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final w = WeatherSummary.of(snap.data!, now);
                final active = {for (final a in seasonAlerts(w, now)) a.kind};
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(app.t('cal.weatherIntro')),
                    const SizedBox(height: 8),
                    Text(
                      '${app.t('cal.rainPast')}: ${w.rainPast7.round()} mm · '
                      '${app.t('cal.rainNext')}: ${w.rainNext7.round()} mm',
                      key: const Key('cal-rain'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    for (final k in SeasonAlertKind.values)
                      Card(
                        key: Key('rule-${k.name}'),
                        color: active.contains(k)
                            ? context.tint(Color(0xFFFFF4E0))
                            : null,
                        child: ListTile(
                          leading: Icon(
                            active.contains(k)
                                ? Icons.notifications_active
                                : Icons.schedule,
                            color: active.contains(k)
                                ? context.ink(Color(0xFF9C5B00))
                                : context.ink(Colors.black38),
                          ),
                          title: Text(app.t('season.${k.name}')),
                          subtitle: Text(
                            '${app.t('season.${k.name}.when')}\n'
                            '${active.contains(k) ? app.t('cal.activeNow') : app.t('cal.notNow')}',
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      app.t('cal.weatherDraft'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
