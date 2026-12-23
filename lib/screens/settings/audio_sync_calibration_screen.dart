import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../mpv/mpv.dart';
import '../../mpv/player/platform/player_android.dart';
import '../../services/audio_calibration_session.dart';
import '../../services/settings_service.dart';
import '../../services/powerlink/powerlink_app_client.dart';

/// Offline, encoded white-outline timing target and dual-tone pulses played through the same
/// Media3 audio/video path as movies. The 5.1 AAC source exercises the matrix.
class AudioSyncCalibrationScreen extends StatefulWidget {
  const AudioSyncCalibrationScreen({super.key});

  @override
  State<AudioSyncCalibrationScreen> createState() => _AudioSyncCalibrationScreenState();
}

class _AudioSyncCalibrationScreenState extends State<AudioSyncCalibrationScreen> {
  final _settings = SettingsService.instance;
  late final bool _matrix = _settings.read(SettingsService.proLogicMatrixEnabled);
  late final _pref = _matrix ? SettingsService.proLogicCalibrationMs : SettingsService.audioCalibrationMs;
  late final _session = AudioCalibrationSession(_settings.read(_pref));
  late final Future<void> _startup;
  PlayerAndroid? _player;
  Directory? _temp;
  StreamSubscription<bool>? _completed;
  StreamSubscription<PlayerError>? _errors;
  Future<void>? _previewTask;
  Future<void>? _repeatTask;
  int? _appliedMs;
  bool _ready = false;
  bool _applying = false;
  bool _saving = false;
  bool _repeating = false;
  bool _fetching = false;
  bool _recording = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startup = _start();
    unawaited(_startup);
  }

  Future<void> _start() async {
    try {
      final bytes = await rootBundle.load('assets/powerplay_av_sync.mp4');
      if (!mounted) return;
      final temp = await Directory.systemTemp.createTemp('powerplay-sync-');
      _temp = temp;
      if (!mounted) return;
      final file = await File('${temp.path}/sync.mp4').writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      if (!mounted) return;
      final player = PlayerAndroid();
      _player = player;
      _errors = player.streams.error.listen((error) {
        if (mounted) {
          setState(() {
            _error = error.message;
            _ready = false;
          });
        }
      });
      _completed = player.streams.completed.listen((ended) {
        if (ended && mounted && _ready && !_repeating && !_saving) {
          final task = _repeat(player);
          _repeatTask = task;
          unawaited(task);
        }
      });
      setState(() {});
      await player.setAudioPassthrough(false);
      await player.setProLogicEnabled(_matrix);
      await player.setVolume(50);
      await player.setCalibrationPreview(_session.previewMs);
      if (!mounted) return;
      await player.open(Media(file.uri.toString()));
      if (mounted && _error == null) {
        setState(() {
          _appliedMs = _session.previewMs;
          _ready = true;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not start timing test: $error');
    }
  }

  Future<void> _repeat(PlayerAndroid player) async {
    _repeating = true;
    try {
      await player.seek(Duration.zero);
      if (mounted) await player.play();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Could not repeat test: $error';
          _ready = false;
        });
      }
    } finally {
      _repeating = false;
    }
  }

  // Keep D-pad focus on the selected control while native writes are in
  // flight. Serialize writes, coalesce rapid presses, and only save once the
  // selected preview has actually been applied.
  void _change(VoidCallback change) {
    if (!_ready || _saving || _fetching) return;
    setState(() {
      change();
      _error = null;
    });
    if (_applying || _appliedMs == _session.previewMs) return;
    final task = _drainPreview();
    _previewTask = task;
    unawaited(task);
  }

  Future<void> _drainPreview() async {
    setState(() => _applying = true);
    try {
      while (mounted && _ready && _appliedMs != _session.previewMs) {
        final next = _session.previewMs;
        await _player!.setCalibrationPreview(next);
        if (!mounted) return;
        setState(() => _appliedMs = next);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _appliedMs = null;
          _error = 'Could not update timing. Adjust again to retry: $error';
        });
      }
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  Future<void> _loadPowerLinkCalibration() async {
    if (!_ready || _saving || _applying || _fetching || _session.comparing) return;
    final baseline = _session.previewMs;
    setState(() { _fetching = true; _error = null; });
    try {
      final identity = await PowerLinkAppCredentials().load();
      if (identity == null) {
        throw const FormatException('Pair this Fire TV in PowerLink settings first');
      }
      final target = await const PowerLinkAppClient().fetchCalibration(
        identity, proLogic: _matrix, currentPreviewMs: baseline,
      );
      if (!mounted) return;
      if (target == null) {
        throw const FormatException('No current measurement. Analyze and send a preview from Home Assistant.');
      }
      if (!_ready || _session.previewMs != baseline) {
        throw const FormatException('Preview changed during calibration. Try again.');
      }
      setState(() => _fetching = false);
      // Same serialized native preview as manual adjustments. Persistence is
      // still controlled exclusively by the existing Save button.
      _change(() => _session.adjustBy(target - baseline));
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is FormatException
              ? error.message
              : 'Could not load PowerLink calibration. Check your Home Assistant connection.';
        });
      }
    } finally {
      if (mounted && _fetching) setState(() => _fetching = false);
    }
  }

  bool get _canSave =>
      _ready && !_saving && !_applying && !_fetching && !_session.comparing &&
      _appliedMs == _session.tunedMs;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    try {
      await _settings.write(_pref, _session.tunedMs);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Could not save timing: $error';
          _saving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    unawaited(_cleanup().catchError((Object _) {}));
    super.dispose();
  }

  Future<void> _cleanup() async {
    // Startup may still be copying the asset or opening the player. Let it
    // observe unmount before releasing its resources; never delete mid-copy.
    await _startup;
    await _completed?.cancel();
    await _errors?.cancel();
    await _previewTask;
    await _repeatTask;
    try {
      await _player?.dispose();
    } finally {
      final temp = _temp;
      if (temp != null && await temp.exists()) await temp.delete(recursive: true);
    }
  }

  String _signed(int ms) => ms > 0 ? '+$ms ms' : '$ms ms';

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final enabled = _ready && !_saving && !_fetching;
    final theme = Theme.of(context);
    final preview = _session.previewMs;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: _recording ? null : AppBar(title: const Text('Audio/video synchronization')),
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            Expanded(
              child: player == null
                  ? Center(
                      child: _error == null
                          ? const CircularProgressIndicator()
                          : const Text('Timing test unavailable'),
                    )
                  : Video(player: player),
            ),
            if (_recording)
              ColoredBox(
                color: Colors.black,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Preview: ${_signed(preview)}  ·  ', style: const TextStyle(color: Colors.white)),
                    TextButton(
                      autofocus: true,
                      onPressed: () => setState(() => _recording = false),
                      child: const Text('Return to calibration controls'),
                    ),
                  ],
                ),
              )
            else ColoredBox(
              color: theme.colorScheme.surface,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.62),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Column(
                    children: [
                      Text(
                        '${_matrix ? 'Pro Logic' : 'Standard PCM'} · ${_session.comparing ? 'Saved' : 'Tuned'}: ${_signed(preview)}'
                        '${_applying ? ' · Applying…' : ''}',
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const Text(
                        'Hear the chirp before the white flash? Delay audio (+). After the flash? Advance audio (−). '
                        'Record the full white outline for PowerLink automatic calibration.',
                        textAlign: TextAlign.center,
                      ),
                      if (_error != null)
                        Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                      const SizedBox(height: 6),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          OutlinedButton(
                            onPressed: enabled ? () => _change(() => _session.adjustBy(-50)) : null,
                            child: const Text('Earlier −50'),
                          ),
                          OutlinedButton(
                            autofocus: true,
                            onPressed: enabled ? () => _change(() => _session.adjustBy(-10)) : null,
                            child: const Text('Earlier −10'),
                          ),
                          OutlinedButton(
                            onPressed: enabled ? () => _change(() => _session.adjustBy(10)) : null,
                            child: const Text('Later +10'),
                          ),
                          OutlinedButton(
                            onPressed: enabled ? () => _change(() => _session.adjustBy(50)) : null,
                            child: const Text('Later +50'),
                          ),
                        ],
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          OutlinedButton(
                            onPressed: enabled && !_applying && !_session.comparing
                                ? () => setState(() => _recording = true) : null,
                            child: const Text('Record fullscreen'),
                          ),
                          OutlinedButton(
                            onPressed: enabled ? () => _change(_session.reset) : null,
                            child: const Text('Reset to 0'),
                          ),
                          OutlinedButton(
                            onPressed: enabled ? () => _change(_session.toggleComparison) : null,
                            child: Text(
                              _session.comparing ? 'Return to tuned (${_signed(_session.tunedMs)})'
                                  : 'Compare saved (${_signed(_session.savedMs)})',
                            ),
                          ),
                          OutlinedButton(
                            onPressed: enabled && !_applying && !_session.comparing
                                ? _loadPowerLinkCalibration : null,
                            child: Text(_fetching ? 'Loading PowerLink…' : 'Load PowerLink calibration'),
                          ),
                          FilledButton(
                            onPressed: _canSave ? _save : null,
                            child: const Text('Save calibration'),
                          ),
                        ],
                      ),
                      const Text(
                        'Back cancels. Saved offsets apply to this device and audio mode; per-title offsets remain separate.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

