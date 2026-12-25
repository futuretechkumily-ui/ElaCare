import 'package:flutter_test/flutter_test.dart';
import 'package:highrange_agri/l10n/strings.dart';
import 'package:highrange_agri/workforce/speech_text.dart';

void main() {
  test('short English months are read in full', () {
    expect(forSpeech('Auction of 25 Dec', AppLang.ml), 'Auction of 25 ഡിസംബർ');
    expect(forSpeech('25 DEC 2026', AppLang.en), '25 December 2026');
    expect(forSpeech('Sept. and Oct', AppLang.en), 'September and October');
    expect(forSpeech('May 3', AppLang.en), 'May 3');
    expect(forSpeech('Decide later', AppLang.en), 'Decide later');
  });

  test('Malayalam short months only as whole words', () {
    expect(forSpeech('നവം–ഡിസം കൂടുതൽ', AppLang.ml), 'നവംബർ–ഡിസംബർ കൂടുതൽ');
    expect(forSpeech('ഡിസം. മഞ്ഞ്', AppLang.ml), 'ഡിസംബർ മഞ്ഞ്');
    expect(forSpeech('മാർച്ച് ഡിസംബർ', AppLang.ml), 'മാർച്ച് ഡിസംബർ');
  });

  test('numeric dates', () {
    expect(forSpeech('തീയതി 25/12/2026', AppLang.ml), 'തീയതി 25 ഡിസംബർ 2026');
    expect(forSpeech('3-1-2027', AppLang.hi), '3 जनवरी 2027');
    expect(forSpeech('45/13/2026', AppLang.en), '45/13/2026');
  });
}
