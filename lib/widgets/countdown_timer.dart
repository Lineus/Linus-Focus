import 'dart:async';
import 'package:flutter/material.dart';

class CountdownTimer extends StatefulWidget {
  final Duration initialDuration;
  final VoidCallback? onFinished;
  final void Function(Duration)? onTick;

  const CountdownTimer({
    super.key,
    required this.initialDuration,
    this.onFinished,
    this.onTick,
  });

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer> {
  late Duration remaining;
  Timer? _timer;
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    remaining = widget.initialDuration;
    _startTimer();
  }

  void _startTimer() {
    if (_isRunning) return;
    _isRunning = true;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (mounted) {
        setState(() {
          if (remaining.inSeconds > 0) {
            remaining = Duration(seconds: remaining.inSeconds - 1);
            widget.onTick?.call(remaining);
          } else {
            _timer?.cancel();
            _isRunning = false;
            widget.onFinished?.call();
          }
        });
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    _isRunning = false;
  }

  void _resetTimer() {
    _pauseTimer();
    setState(() {
      remaining = widget.initialDuration;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final minutes = remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$minutes:$seconds',
          style: Theme.of(context).textTheme.displayLarge,
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: _isRunning ? _pauseTimer : _startTimer,
              child: Text(_isRunning ? '暂停' : '开始'),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: _resetTimer,
              child: const Text('重置'),
            ),
          ],
        ),
      ],
    );
  }
}
