import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/constants.dart';

/// A tap counter that counts up from 0 to 95.
///
/// Each tap on the screen increments the number by one. When it reaches 95,
/// the counter stops, the device vibrates, and a short alarm plays.
class CounterScreen extends StatefulWidget {
  const CounterScreen({super.key});

  @override
  State<CounterScreen> createState() => _CounterScreenState();
}

class _CounterScreenState extends State<CounterScreen> {
  static const int _target = 95;
  static const String _alarmAsset = 'audio/bell.mp3';

  int _count = 0;
  bool _finished = false;
  AudioPlayer? _alarmPlayer;

  @override
  void dispose() {
    _alarmPlayer?.dispose();
    super.dispose();
  }

  void _increment() {
    if (_finished) return;

    setState(() {
      _count++;
      if (_count >= _target) {
        _count = _target;
        _finished = true;
      }
    });

    if (_finished) {
      _onComplete();
    }
  }

  Future<void> _onComplete() async {
    HapticFeedback.vibrate();
    try {
      final player = _alarmPlayer ??= AudioPlayer();
      await player.stop();
      await player.play(AssetSource(_alarmAsset));
    } catch (_) {
      // A playback failure must not break the counter.
    }
  }

  void _reset() {
    setState(() {
      _count = 0;
      _finished = false;
    });
    _stopAlarm();
  }

  Future<void> _stopAlarm() async {
    try {
      await _alarmPlayer?.stop();
    } catch (_) {
      // Ignore playback errors when stopping the alarm.
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final shortestSide = MediaQuery.sizeOf(context).shortestSide;
    final numberSize = (shortestSide * 0.5).clamp(140.0, 360.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Alláh'u'abhá"),
        centerTitle: true,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset counter',
            onPressed: _count == 0 ? null : _reset,
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _increment,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                '$_count',
                style: TextStyle(
                  fontSize: numberSize,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                  height: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
