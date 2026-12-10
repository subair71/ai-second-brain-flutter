import 'package:flutter_test/flutter_test.dart';
import 'package:second_brain/data/session_microphone.dart';

void main() {
  test('Silence and a short noise do not trigger a turn', () {
    final detector = SpeechPauseDetector();
    for (var ms = 0; ms <= 5000; ms += 100) {
      final power = ms == 2000 ? 0.95 : 0.03;
      expect(detector.add(power, Duration(milliseconds: ms)), isFalse);
    }
  });

  test(
    'Speech followed by a natural pause sends once, short pauses do not',
    () {
      final detector = SpeechPauseDetector();
      final sent = <int>[];
      for (var ms = 0; ms <= 6000; ms += 100) {
        final talking = ms <= 700 || (ms >= 1800 && ms <= 2400);
        if (detector.add(talking ? 0.75 : 0.05, Duration(milliseconds: ms))) {
          sent.add(ms);
        }
      }
      expect(sent, hasLength(1));
      expect(sent.single, inInclusiveRange(4100, 4500));
    },
  );

  test('A suspended or unavailable meter cannot count as a pause', () {
    final detector = SpeechPauseDetector();
    for (var ms = 0; ms <= 800; ms += 100) {
      expect(detector.add(0.8, Duration(milliseconds: ms)), isFalse);
    }
    expect(detector.add(0, const Duration(seconds: 1)), isFalse);
    expect(detector.add(double.nan, const Duration(seconds: 2)), isFalse);
    expect(detector.add(0, const Duration(seconds: 12)), isFalse);
    for (var ms = 12100; ms < 13600; ms += 100) {
      expect(detector.add(0, Duration(milliseconds: ms)), isFalse);
    }
    expect(detector.add(0, const Duration(milliseconds: 13600)), isTrue);
  });
}
