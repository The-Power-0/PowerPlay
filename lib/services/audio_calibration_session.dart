/// In-memory calibration controls. Only Save persists the tuned value.
class AudioCalibrationSession {
  static const minMs = -1000;
  static const maxMs = 1000;

  final int savedMs;
  int _tunedMs;
  bool _comparing = false;

  AudioCalibrationSession(int savedMs)
    : savedMs = clampMs(savedMs),
      _tunedMs = clampMs(savedMs);

  static int clampMs(int value) => value.clamp(minMs, maxMs).toInt();

  int get tunedMs => _tunedMs;
  bool get comparing => _comparing;
  int get previewMs => comparing ? savedMs : tunedMs;

  void adjustBy(int deltaMs) {
    _comparing = false;
    _tunedMs = clampMs(_tunedMs + deltaMs);
  }

  void reset() {
    _comparing = false;
    _tunedMs = 0;
  }

  void toggleComparison() => _comparing = !_comparing;
}
