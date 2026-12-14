import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/services/audio_calibration_session.dart';

void main() {
  test('directional adjustments accumulate and clamp without altering saved value', () {
    final session = AudioCalibrationSession(80);
    session.adjustBy(-50);
    session.adjustBy(-10);
    expect(session.tunedMs, 20);
    expect(session.previewMs, 20);
    session.adjustBy(2000);
    expect(session.tunedMs, 1000);
    session.adjustBy(-3000);
    expect(session.tunedMs, -1000);
    expect(session.savedMs, 80);
  });

  test('A/B comparison returns to tuning; edits resume from tuned, not saved', () {
    final session = AudioCalibrationSession(-70);
    session.adjustBy(50);
    session.toggleComparison();
    expect(session.comparing, isTrue);
    expect(session.previewMs, -70);
    expect(session.tunedMs, -20);
    session.toggleComparison();
    expect(session.previewMs, -20);
    session.toggleComparison();
    session.adjustBy(10);
    expect(session.comparing, isFalse);
    expect(session.previewMs, -10);
    expect(session.savedMs, -70);
  });

  test('reset previews zero and preserves original comparison value', () {
    final session = AudioCalibrationSession(120);
    session.toggleComparison();
    session.reset();
    expect(session.comparing, isFalse);
    expect(session.previewMs, 0);
    session.toggleComparison();
    expect(session.previewMs, 120);
  });

  test('invalid old preferences are bounded', () {
    expect(AudioCalibrationSession(2000).savedMs, 1000);
    expect(AudioCalibrationSession(-2000).previewMs, -1000);
  });
}
