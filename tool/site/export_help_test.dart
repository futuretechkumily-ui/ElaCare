// Writes the in-app help guides and Crop Doctor problem list to
// docs/assets/*.json for the website. Run after changing them:
//   flutter test tool/site/export_help_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/doctor/diseases.dart';
import 'package:highrange_agri/help/help_guides.dart';
import 'package:highrange_agri/l10n/strings.dart';

void main() {
  test('export help guides for the website', () {
    final out = [
      for (final g in helpGuides)
        {
          'id': g.id,
          'roles': [for (final r in g.roles) r.name],
          for (final l in [AppLang.ml, AppLang.en])
            l.code: {
              'title': g.of(l).$1,
              'sub': g.of(l).$2,
              'steps': g.of(l).$3,
            },
        },
    ];
    File('docs/assets/help.json')
        .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
    expect(out, isNotEmpty);
  });

  test('export Crop Doctor problems for the website', () {
    final out = [
      for (final d in diseases)
        {
          'id': d.id,
          'crop': d.crop.name,
          'urgent': d.urgent,
          'months': d.months,
          'ml': d.name[AppLang.ml] ?? d.name[AppLang.en],
          'en': d.name[AppLang.en],
          'signs_ml': d.signs[AppLang.ml] ?? d.signs[AppLang.en] ?? '',
          'signs_en': d.signs[AppLang.en] ?? '',
        },
    ];
    File('docs/assets/doctor.json')
        .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
    expect(out, isNotEmpty);
  });
}
