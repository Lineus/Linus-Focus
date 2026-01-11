import 'dart:async';
import 'package:flutter/services.dart';

/// 前台应用监听服务
/// 监听当前前台应用是否在锁定列表中
class ForegroundAppMonitor {
  static const platform = MethodChannel('com.example.linus_focus/foreground');
  
  static StreamController<String>? _appChangeController;
  static StreamSubscription? _subscription;
  static bool _isMonitoring = false;
  static bool _nativeMonitoringStarted = false;
  
  /// 启动前台应用监听
  /// 返回前台应用包名的 Stream
  static Stream<String> startMonitoring() {
    if (_appChangeController == null) {
      _appChangeController = StreamController<String>.broadcast();
      _startNativeListener();
    }
    _isMonitoring = true;
    print('ForegroundAppMonitor: 启动监听');
    return _appChangeController!.stream;
  }
  
  /// 停止监听
  static void stopMonitoring() {
    _isMonitoring = false;
    _subscription?.cancel();
  }
  
  /// 启动原生监听器
  static void _startNativeListener() {
    print('ForegroundAppMonitor: 设置 MethodCallHandler');
    platform.setMethodCallHandler((call) async {
      if (call.method == 'onForegroundAppChanged') {
        final packageName = call.arguments as String?;
        print('ForegroundAppMonitor: 收到前台应用变化: $packageName');
        if (packageName != null && _isMonitoring) {
          _appChangeController?.add(packageName);
        }
      }
      return null;
    });
    
    // 启动原生端的监听
    if (!_nativeMonitoringStarted) {
      try {
        print('ForegroundAppMonitor: 调用 Kotlin startMonitoring');
        platform.invokeMethod('startMonitoring').then((_) {
          _nativeMonitoringStarted = true;
          print('ForegroundAppMonitor: Kotlin startMonitoring 成功');
        }).catchError((e) {
          print('ForegroundAppMonitor: 启动应用监听失败: $e');
        });
      } catch (e) {
        print('ForegroundAppMonitor: 启动应用监听异常: $e');
      }
    }
  }
  
  /// 获取当前前台应用
  static Future<String?> getCurrentForegroundApp() async {
    try {
      final String packageName = await platform.invokeMethod('getCurrentForegroundApp');
      return packageName;
    } catch (e) {
      print('获取前台应用失败: $e');
      return null;
    }
  }
  
  /// 清理资源
  static void dispose() {
    _subscription?.cancel();
    _appChangeController?.close();
    _appChangeController = null;
    _isMonitoring = false;
  }
}
