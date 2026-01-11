// 专注会话模型
class FocusSession {
  final DateTime startTime;
  final Duration duration;
  final List<String> lockedApps;
  
  FocusSession({
    required this.startTime,
    required this.duration,
    required this.lockedApps,
  });

  // 计算结束时间
  DateTime get endTime => startTime.add(duration);
  
  // 检查是否已到时间
  bool get isTimeUp => DateTime.now().isAfter(endTime);
  
  // 剩余时间
  Duration get remainingTime {
    final now = DateTime.now();
    if (isTimeUp) return Duration.zero;
    return endTime.difference(now);
  }

  // 格式化的剩余时间字符串
  String get remainingTimeString {
    final remaining = remainingTime;
    if (remaining.inSeconds <= 0) return "时间到";
    
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes % 60;
    final seconds = remaining.inSeconds % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }

  // 计算进度百分比
  double get progress {
    if (isTimeUp) return 1.0;
    
    final totalSeconds = duration.inSeconds;
    final elapsedSeconds = DateTime.now().difference(startTime).inSeconds;
    
    return elapsedSeconds / totalSeconds;
  }
}