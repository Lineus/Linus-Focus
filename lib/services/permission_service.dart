import 'package:flutter/services.dart';

/// 权限检查服务
class PermissionService {
  static const platform = MethodChannel('com.example.linus_focus/permissions');
  
  /// 检查 PACKAGE_USAGE_STATS 权限是否已授予
  static Future<bool> hasUsageStatsPermission() async {
    try {
      final bool result = await platform.invokeMethod('hasUsageStatsPermission');
      return result;
    } catch (e) {
      print('检查权限时出错: $e');
      return false;
    }
  }
  
  /// 请求打开使用权限设置页（会跳转到系统设置）
  static Future<void> requestUsageStatsPermission() async {
    try {
      await platform.invokeMethod('openUsageAccessSettings');
    } catch (e) {
      print('打开使用权限设置时出错: $e');
    }
  }

  /// 显示权限提示信息
  static String getPermissionHint() {
    return '''
应用需要以下权限才能正常工作：

📊 使用权限 (Usage Stats Permission)
• 这个权限允许应用在后台检测其他应用是否打开
• 这是应用锁定功能的核心权限

如何启用：
1. 打开设备设置
2. 进入 应用 → 权限 (或 应用管理)
3. 找到 "Linus Focus" 应用
4. 启用 "使用权限" 权限
5. 重启此应用

⚠️ 注意：即使授予了权限，系统也可能需要几秒钟来生效。
    ''';
  }
}
