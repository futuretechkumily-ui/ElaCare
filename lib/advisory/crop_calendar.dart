/// Annual fertilizer and plant-protection calendar for cardamom and pepper.
///
/// DRAFT agronomy content based on general Spices Board / ICRI / KAU practice.
/// Timings and products must be reviewed by an agronomist before launch.
/// Doses are deliberately not given here: they depend on soil test and plant age.
library;

enum Crop { cardamom, pepper }

enum TaskKind { fertilizer, spray, care }

class CalendarTemplate {
  const CalendarTemplate(
    this.id,
    this.crop,
    this.month,
    this.day,
    this.kind, {
    this.chemical,
    this.minAgeYears = 0,
  });
  final String id;
  final Crop crop;
  final int month;
  final int day;
  final TaskKind kind;

  /// Active chemical name, matching the chemical master list.
  final String? chemical;

  /// Task applies only to plants at least this old.
  final int minAgeYears;

  /// String-table key for the title, for example `cal.cd_fert1`.
  String get titleKey => 'cal.$id';
}

const calendarTemplates = <CalendarTemplate>[
  // Cardamom
  // Expert: lime after the summer rains, done by about May 15.
  CalendarTemplate('cd_lime', Crop.cardamom, 5, 1, TaskKind.care),
  CalendarTemplate('cd_fert1', Crop.cardamom, 5, 20, TaskKind.fertilizer),
  CalendarTemplate(
    'cd_rot1',
    Crop.cardamom,
    6,
    5,
    TaskKind.spray,
    chemical: 'Bordeaux mixture 1%',
  ),
  CalendarTemplate(
    'cd_rot2',
    Crop.cardamom,
    8,
    1,
    TaskKind.spray,
    chemical: 'Copper Oxychloride 50% WP',
  ),
  CalendarTemplate(
    'cd_thrips1',
    Crop.cardamom,
    3,
    15,
    TaskKind.spray,
    minAgeYears: 2,
  ),
  CalendarTemplate(
    'cd_thrips2',
    Crop.cardamom,
    9,
    1,
    TaskKind.spray,
    minAgeYears: 2,
  ),
  CalendarTemplate('cd_fert2', Crop.cardamom, 9, 20, TaskKind.fertilizer),
  CalendarTemplate('cd_mulch', Crop.cardamom, 12, 1, TaskKind.care),
  // Black pepper
  CalendarTemplate('pp_lime', Crop.pepper, 4, 20, TaskKind.care),
  CalendarTemplate(
    'pp_rot1',
    Crop.pepper,
    6,
    1,
    TaskKind.spray,
    chemical: 'Bordeaux mixture 1%',
  ),
  CalendarTemplate('pp_fert1', Crop.pepper, 6, 15, TaskKind.fertilizer),
  CalendarTemplate(
    'pp_rot2',
    Crop.pepper,
    8,
    15,
    TaskKind.spray,
    chemical: 'Copper Oxychloride 50% WP',
  ),
  CalendarTemplate(
    'pp_pollu',
    Crop.pepper,
    9,
    5,
    TaskKind.spray,
    minAgeYears: 3,
  ),
  CalendarTemplate('pp_fert2', Crop.pepper, 10, 1, TaskKind.fertilizer),
  CalendarTemplate('pp_mulch', Crop.pepper, 11, 25, TaskKind.care),
];

class CalendarTask {
  const CalendarTask(this.template, this.due);
  final CalendarTemplate template;
  final DateTime due;
}

/// Tasks for [crops] (crop → plant age in years) from [from] for the next [days] days, soonest first.
List<CalendarTask> upcomingTasks(
  Map<Crop, int> crops,
  DateTime from, {
  int days = 365,
}) {
  final start = DateTime(from.year, from.month, from.day);
  final end = start.add(Duration(days: days));
  final tasks = <CalendarTask>[];
  for (final t in calendarTemplates) {
    final age = crops[t.crop];
    if (age == null || age < t.minAgeYears) continue;
    for (final year in [start.year, start.year + 1]) {
      final due = DateTime(year, t.month, t.day);
      if (!due.isBefore(start) && due.isBefore(end)) {
        tasks.add(CalendarTask(t, due));
      }
    }
  }
  tasks.sort((a, b) => a.due.compareTo(b.due));
  return tasks;
}
