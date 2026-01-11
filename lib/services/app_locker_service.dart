import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import '../models/app_info.dart';
import '../models/focus_session.dart';
import 'dart:convert';
import 'dart:async';
import 'foreground_app_monitor.dart';
import '../widgets/app_lock_dialog.dart';

class AppLockerService {
  static const String _lockedAppsKey = 'locked_apps';
  static StreamSubscription<String>? _appMonitorSubscription;
  static bool _isLockingActive = false;
  static List<String> _currentLockedPackages = [];
  
  // 获取已锁定的应用列表
  static Future<List<AppInfo>> getLockedApps() async {
    final prefs = await SharedPreferences.getInstance();
    final String? appsJson = prefs.getString(_lockedAppsKey);
    
    if (appsJson == null || appsJson.isEmpty) return [];
    
    try {
      // 解析 JSON
      final List<dynamic> appsList = jsonDecode(appsJson);
      return appsList.map((item) => AppInfo.fromMap(item)).toList();
    } catch (e) {
      print('解析锁定应用列表失败: $e');
      return [];
    }
  }
  
  // 保存锁定的应用列表
  static Future<void> saveLockedApps(List<AppInfo> apps) async {
    final prefs = await SharedPreferences.getInstance();
    
    // 转换为 JSON 字符串存储
    final List<Map<String, dynamic>> appsMap = 
        apps.map((app) => app.toMap()).toList();
    
    final String appsJson = jsonEncode(appsMap);
    await prefs.setString(_lockedAppsKey, appsJson);
  }
  
  // 添加应用到锁定列表
  static Future<void> addLockedApp(AppInfo app) async {
    final List<AppInfo> currentApps = await getLockedApps();
    if (!currentApps.any((a) => a.packageName == app.packageName)) {
      currentApps.add(app);
      await saveLockedApps(currentApps);
    }
  }
  
  // 从锁定列表移除应用
  static Future<void> removeLockedApp(String packageName) async {
    final List<AppInfo> currentApps = await getLockedApps();
    currentApps.removeWhere((app) => app.packageName == packageName);
    await saveLockedApps(currentApps);
  }
  
  // 检查应用是否被锁定
  static Future<bool> isAppLocked(String packageName) async {
    final List<AppInfo> lockedApps = await getLockedApps();
    return lockedApps.any((app) => app.packageName == packageName);
  }
  
  /// 启动应用锁定服务
  /// 监听前台应用，如果是锁定的应用则显示对话框
  static void startLockingService(BuildContext context, FocusSession session) {
    _isLockingActive = true;
    _currentLockedPackages = session.lockedApps;
    
    print('启动应用锁定服务，锁定的应用: $_currentLockedPackages');
    
    // 启动前台应用监听并接收 Stream
    _appMonitorSubscription = ForegroundAppMonitor.startMonitoring().listen((packageName) {
      print('检测到前台应用: $packageName');
      
      // 检查是否是锁定的应用（排除自身应用）
      if (_currentLockedPackages.contains(packageName) && 
          packageName != 'com.example.linus_focus' &&
          _isLockingActive &&
          context.mounted) {
        print('检测到锁定应用被打开: $packageName');
        _showLockDialog(context, packageName, session);
      }
    });
  }
  
  /// 显示应用锁定对话框
  static void _showLockDialog(BuildContext context, String packageName, FocusSession session) {
    // 首先，尝试将我们的应用恢复到前台
    _bringAppToForeground();
    
    // 等待更长的时间确保应用已经处于前台
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!context.mounted) return;
      print('ShowLockDialog: Showing for package=$packageName');
      showDialog(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,  // 确保使用root navigator
        builder: (context) => WillPopScope(
          onWillPop: () async => false,  // 阻止返回键关闭
          child: AppLockDialog(
            packageName: packageName,
            focusSession: session,
            onDismiss: () {
              print('LockDialog: onDismiss called');
              // 对话框关闭时返回主屏幕
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
        ),
      );
    });
  }
  
  /// 将应用恢复到前台
  static Future<void> _bringAppToForeground() async {
    const platform = MethodChannel('com.example.linus_focus/foreground');
    try {
      await platform.invokeMethod('bringToForeground');
    } catch (e) {
      print('无法将应用恢复到前台: $e');
    }
  }
  
  /// 停止锁定服务
  static void stopLockingService() {
    print('停止应用锁定服务');
    _isLockingActive = false;
    _appMonitorSubscription?.cancel();
    ForegroundAppMonitor.stopMonitoring();
  }
  
  /// 清理资源
  static void dispose() {
    stopLockingService();
    ForegroundAppMonitor.dispose();
  }
}