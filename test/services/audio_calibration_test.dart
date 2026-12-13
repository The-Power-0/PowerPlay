import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/mpv/player/platform/player_android.dart';
import 'package:plezy/services/settings_service.dart';

void main() {
  test('device timing adds to the independently stored item timing', () {
    expect(PlayerAndroid.calibratedDelay(0.100, 150), closeTo(0.250, 1e-9));
    expect(PlayerAndroid.calibratedDelay(-0.100, 20), closeTo(-0.080, 1e-9));
    expect(PlayerAndroid.calibratedDelay(0.0, -180), closeTo(-0.180, 1e-9));
    expect(PlayerAndroid.calibratedDelay(60.0, 1000), 60.0);
    expect(PlayerAndroid.calibratedDelay(0.0, 5000), 1.0);
  });
  test('normal and matrix calibrations are independent device-only preferences', () {
    expect(SettingsService.audioCalibrationMs.key, isNot(SettingsService.proLogicCalibrationMs.key));
    expect(SettingsService.portablePrefs, isNot(contains(SettingsService.audioCalibrationMs)));
    expect(SettingsService.portablePrefs, isNot(contains(SettingsService.proLogicCalibrationMs)));
  });
}
