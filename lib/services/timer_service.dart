// 简化版TimerService，避免StreamController问题
import "../models/focus_session.dart";
class TimerService {
  FocusSession? _currentSession;
  bool _isRunning = false;
  
  // 开始新的专注会话
  void startSession({
    required Duration duration,
    required List<String> lockedApps,
  }) {
    _currentSession = FocusSession(
      startTime: DateTime.now(),
      duration: duration,
      lockedApps: lockedApps,
    );
    _isRunning = true;
  }
  
  // 结束当前会话
  void endSession() {
    _isRunning = false;
  }
  
  // 获取当前会话
  FocusSession? get currentSession => _currentSession;
  
  // 检查是否有进行中的会话
  bool get isSessionActive => _isRunning && _currentSession != null;
  
  // 获取更新后的会话（带最新时间）
  FocusSession? getUpdatedSession() {
    if (_currentSession == null) return null;
    
    // 返回一个新的FocusSession，更新进度
    return FocusSession(
      startTime: _currentSession!.startTime,
      duration: _currentSession!.duration,
      lockedApps: _currentSession!.lockedApps,
    );
  }
  
  // 清理资源
  void dispose() {
    // 简单版本不需要清理
  }
}