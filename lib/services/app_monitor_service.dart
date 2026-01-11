import 'dart:async';
import 'package:usage_stats/usage_stats.dart';
import '../services/window_manager_service.dart';
import '../models/app_info.dart';

class AppMonitorService {
  static Timer? _monitorTimer;
  static String? _lastForegroundApp;

  // 新增：在本文件内获取前台应用，避免引用 lib_backup 文件
  static Future<String?> _getCurrentForegroundApp() async {
    try {
      List<UsageInfo> usageInfoList = await UsageStats.queryUsageStats(
        DateTime.now().subtract(Duration(seconds: 5)),
        DateTime.now(),
      );

      if (usageInfoList.isEmpty) return null;

      UsageInfo recentApp = usageInfoList.reduce((current, next) {
        // 显式将 lastTimeUsed 转为 int，避免比较时报错
        final int cTime = (current.lastTimeUsed ?? 0) is int
            ? (current.lastTimeUsed as int)
            : int.tryParse('${current.lastTimeUsed}') ?? 0;
        final int nTime = (next.lastTimeUsed ?? 0) is int
            ? (next.lastTimeUsed as int)
            : int.tryParse('${next.lastTimeUsed}') ?? 0;
        return cTime > nTime ? current : next;
      });

      return recentApp.packageName;
    } catch (e) {
      print('获取前台应用失败: $e');
      return null;
    }
  }
  
  // 启动应用监听
  static void startMonitoring(List<AppInfo> blockList) {
    if (_monitorTimer != null) return;
    
    _monitorTimer = Timer.periodic(Duration(seconds: 1), (timer) async {
      String? currentApp = await _getCurrentForegroundApp();
      
      if (currentApp != null && currentApp != _lastForegroundApp) {
        _lastForegroundApp = currentApp;
        
        // 检查应用是否在监控列表中
        bool isBlocked = blockList.any((app) => app.packageName == currentApp);
        
        if (isBlocked) {
          print('检测到被限制应用: $currentApp，置顶本应用窗口');
          await WindowManagerService.bringToTop();
        }
      }
    });
    
    print('应用监听已启动');
  }
  
  // 停止应用监听
  static void stopMonitoring() {
    _monitorTimer?.cancel();
    _monitorTimer = null;
    print('应用监听已停止');
  }
}
