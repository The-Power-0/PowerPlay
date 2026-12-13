import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../mpv/mpv.dart';
import '../../mpv/player/platform/player_android.dart';
import '../../services/settings_service.dart';

/// An offline A/V timing sample played by the same Media3 backend as movies.
/// A short simultaneous pulse and flash repeat every two seconds. The 5.1
/// audio also exercises the production matrix when that mode is selected.
class AudioSyncCalibrationScreen extends StatefulWidget {
  const AudioSyncCalibrationScreen({super.key});

  @override
  State<AudioSyncCalibrationScreen> createState() => _AudioSyncCalibrationScreenState();
}

class _AudioSyncCalibrationScreenState extends State<AudioSyncCalibrationScreen> {
  final _settings = SettingsService.instance;
  late final bool _matrix = _settings.read(SettingsService.proLogicMatrixEnabled);
  late final _pref = _matrix ? SettingsService.proLogicCalibrationMs : SettingsService.audioCalibrationMs;
  late int _offset = _settings.read(_pref).clamp(-1000, 1000).toInt();
  PlayerAndroid? _player;
  Directory? _temp;
  StreamSubscription<bool>? _completed;
  StreamSubscription<PlayerError>? _errors;
  bool _ready = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    try {
      final bytes = await rootBundle.load('assets/powerplay_av_sync.mp4');
      final temp = await Directory.systemTemp.createTemp('powerplay-sync-');
      if (!mounted) {
        await temp.delete(recursive: true);
        return;
      }
      _temp = temp;
      final file = await File('${temp.path}/sync.mp4').writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      if (!mounted) return;
      final player = PlayerAndroid();
      _player = player;
      _errors = player.streams.error.listen((error) {
        if (mounted) setState(() { _error = error.message; _ready = false; });
      });
      _completed = player.streams.completed.listen((ended) {
        if (ended && mounted && _ready) unawaited(_repeat(player));
      });
      setState(() {});
      await player.setAudioPassthrough(false);
      await player.setProLogicEnabled(_matrix);
      await player.setVolume(50);
      await player.setCalibrationPreview(_offset);
      if (!mounted) return;
      await player.open(Media(file.uri.toString()));
      if (mounted && _error == null) setState(() => _ready = true);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not start timing test: $error');
    }
  }

  Future<void> _repeat(PlayerAndroid player) async {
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
    }
  }

  Future<void> _adjust(int value) async {
    if (!_ready || _busy) return;
    final next = value.clamp(-1000, 1000).toInt();
    setState(() => _busy = true);
    try {
      await _player!.setCalibrationPreview(next);
      if (mounted) setState(() { _offset = next; _error = null; });
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not update timing: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_ready || _busy) return;
    setState(() => _busy = true);
    try {
      await _settings.write(_pref, _offset);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() { _error = 'Could not save timing: $error'; _busy = false; });
    }
  }

  @override
  void dispose() {
    unawaited(_cleanup().catchError((Object _) {}));
    super.dispose();
  }

  Future<void> _cleanup() async {
    await _completed?.cancel();
    await _errors?.cancel();
    await _player?.dispose();
    final temp = _temp;
    if (temp != null && await temp.exists()) await temp.delete(recursive: true);
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final enabled = _ready && !_busy;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Audio/video synchronization')),
      body: Column(
        children: [
          Expanded(child: player == null ? const Center(child: CircularProgressIndicator()) : Video(player: player)),
          ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_matrix ? 'Pro Logic enabled · 5.1 test' : 'Standard PCM · 5.1 test'),
                  const Text('Adjust until the flash and beep coincide. Positive values delay audio relative to video; negative values advance it.'),
                  Text('$_offset ms', style: Theme.of(context).textTheme.headlineSmall),
                  if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(onPressed: enabled ? () => _adjust(_offset - 50) : null, child: const Text('−50 ms')),
                      OutlinedButton(onPressed: enabled ? () => _adjust(_offset - 10) : null, child: const Text('−10 ms')),
                      OutlinedButton(onPressed: enabled ? () => _adjust(0) : null, child: const Text('Reset')),
                      OutlinedButton(onPressed: enabled ? () => _adjust(_offset + 10) : null, child: const Text('+10 ms')),
                      OutlinedButton(onPressed: enabled ? () => _adjust(_offset + 50) : null, child: const Text('+50 ms')),
                      FilledButton(onPressed: enabled ? _save : null, child: const Text('Save calibration')),
                    ],
                  ),
                  const Text('Applies on this device in the current audio mode. Back cancels; per-title offsets remain separate.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
